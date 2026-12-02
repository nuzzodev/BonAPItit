# app/models/order.rb
class Order < ApplicationRecord
  include AASM

  # Estados que cuentan como "orden en curso" para el dashboard y el KDS.
  IN_PROGRESS_STATUSES = %w[open in_preparation ready served].freeze
  # Estados terminales: la orden ya no admite cambios.
  LOCKED_STATUSES = %w[paid cancelled].freeze
  # Campos que no pueden cambiar una vez que la orden está cerrada.
  IMMUTABLE_TOTAL_ATTRIBUTES = %w[subtotal tax tax_rate tip total].freeze

  belongs_to :customer, optional: true, inverse_of: :orders
  belongs_to :user, inverse_of: :orders

  has_many :order_details, inverse_of: :order
  has_many :payments, inverse_of: :order
  has_many :payment_details, through: :payments

  accepts_nested_attributes_for :order_details, allow_destroy: true, reject_if: :all_blank
  before_validation :assign_tax_rate, on: :create
  before_validation :calculate_totals, unless: :totals_locked?
  after_update_commit :broadcast_kds_refresh, if: :saved_change_to_status?

  # Ciclo de vida de la orden:
  #
  #   open ──start_preparation──▶ in_preparation ──mark_ready──▶ ready
  #     │                              │                          │
  #     │                              └────────serve─────────────┤
  #     │                                                         ▼
  #     └──cancel──▶ cancelled                              served ──pay──▶ paid
  #     ▲                                                         │
  #     └───────────────────reopen (nuevos platillos)─────────────┘
  #
  # Las transiciones solo pueden ocurrir por eventos AASM. Los servicios
  # (`Orders::*`, `OrderDetails::*`) son los encargados de orquestar los
  # efectos secundarios (stock, pagos, detalles) alrededor del evento.
  aasm column: :status do
    state :open, initial: true
    state :in_preparation
    state :ready
    state :served
    state :paid
    state :cancelled

    event :start_preparation do
      transitions from: :open, to: :in_preparation
    end

    event :mark_ready do
      transitions from: %i[open in_preparation],
                  to: :ready,
                  guard: :all_details_ready?
    end

    event :serve do
      transitions from: %i[open in_preparation ready],
                  to: :served,
                  guard: :all_details_served_or_cancelled?
    end

    event :pay do
      transitions from: :served,
                  to: :paid,
                  guard: :all_details_served_or_cancelled?,
                  after: :stamp_closed_at
    end

    event :cancel do
      # Regla de negocio: no se cancela una orden con producción iniciada.
      transitions from: :open,
                  to: :cancelled,
                  guard: :no_prepared_details?,
                  after: :stamp_closed_at
    end

    # Reapertura: si se agregan platillos a una orden lista o servida, la
    # orden vuelve a `open` para que los nuevos detalles aparezcan en el KDS
    # y no se pueda cobrar una orden con producción pendiente.
    event :reopen do
      transitions from: %i[in_preparation ready served], to: :open
    end
  end

  # Derivado de la máquina de estados: una sola fuente de verdad.
  STATUSES = aasm.states.map { |state| state.name.to_s }.freeze

  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validates :opened_at, presence: true
  validates :subtotal, :tax, :tip, :total,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :total_equals_subtotal_plus_tax_and_tip
  validate :totals_immutable_when_locked
  validate :closed_at_immutable_when_locked
  validate :customer_must_be_kept

  def changes_locked?
    LOCKED_STATUSES.include?(status)
  end

  def recalculate_totals!
    order_details.reload
    calculate_totals
    save!
  end

  # Mantiene el estado de la orden alineado con sus detalles cuando éstos
  # cambian por fuera de un servicio (alta, baja o cancelación). Sin esto,
  # una orden podía quedar atascada: p. ej. `in_preparation` con todos sus
  # detalles servidos (imposible de cobrar) o `ready`/`served` con nuevos
  # platillos pendientes (invisibles en el KDS).
  def reconcile_status!
    return if changes_locked? # paid / cancelled: no se toca

    details = order_details.reload.reject(&:cancelled?)

    if details.empty?
      # Ya no queda nada que producir ni servir: la orden vuelve a abrirse
      # para poder agregar platillos o cancelarla.
      reopen! if may_reopen?
    elsif details.any? { |detail| detail.pending? || detail.in_preparation? }
      # Hay producción pendiente: una orden lista o servida ya no lo está.
      reopen! if may_reopen? && (ready? || served?)
    elsif details.all?(&:served?)
      serve! if may_serve?
    elsif details.all? { |detail| detail.ready? || detail.served? }
      mark_ready! if may_mark_ready?
    end
  end

  # La tasa se congela al crear la orden. Si la tasa global cambia después,
  # esta orden conserva la suya y su IVA no se altera.
  def tax_rate
    self[:tax_rate] || current_tax_rate
  end

  private

  # ---- Snapshot de la tasa ----

  def assign_tax_rate
    self[:tax_rate] = current_tax_rate if self[:tax_rate].nil?
  end

  def current_tax_rate
    Setting.tax_rate
  end

  # Una orden pagada o cancelada ya no recalcula sus totales.
  def totals_locked?
    persisted? && LOCKED_STATUSES.include?(status_in_database)
  end

  # ---- Guardas de las transiciones ----

  def all_details_ready?
    details = order_details.reload
    details.any? && details.all? { |detail| detail.ready? || detail.served? }
  end

  def all_details_served_or_cancelled?
    details = order_details.reload
    details.any? { |detail| detail.served? } &&
      details.all? { |detail| detail.served? || detail.cancelled? }
  end

  def no_prepared_details?
    order_details.where(status: OrderDetail::STOCK_CONSUMED_STATUSES).none?
  end

  def stamp_closed_at
    self.closed_at = Time.current
  end

  def closed_at_immutable_when_locked
    return unless persisted? && LOCKED_STATUSES.include?(status_in_database)
    return if will_save_change_to_status? && !attribute_in_database(:closed_at).present? && closed_at.present?
    return unless will_save_change_to_closed_at?

    errors.add(:closed_at, "una orden cerrada no puede modificar closed_at")
  end

  def customer_must_be_kept
    return if customer.nil?
    return unless customer.discarded?

    errors.add(:customer, "un cliente descartado no puede asociarse a una orden")
  end

  def broadcast_kds_refresh
    KdsChannel.broadcast_refresh
  end

  # ---- Cálculos ----

  def calculate_totals
    self.subtotal = order_details.reject(&:marked_for_destruction?)
                                .reject(&:cancelled?)
                                .sum { |detail| detail.subtotal.to_d }

    # IVA congelado: usa la tasa de esta orden, no la vigente en Settings.
    self.tax = (subtotal.to_d * tax_rate.to_d).round(2)

    self.tip = 0.to_d if tip.blank?
    self.total = subtotal + tax + tip
  end

  def total_equals_subtotal_plus_tax_and_tip
    return if total == subtotal + tax + tip

    errors.add(:total, "debe ser igual al subtotal más el impuesto y la propina")
  end

  def totals_immutable_when_locked
    return unless persisted? && LOCKED_STATUSES.include?(status_in_database)

    changed_totals = changed & IMMUTABLE_TOTAL_ATTRIBUTES
    return if changed_totals.empty?

    errors.add(:base, "los totales de una orden cerrada no pueden modificarse")
  end
end
