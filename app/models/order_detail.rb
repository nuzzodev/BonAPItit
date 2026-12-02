# app/models/order_detail.rb
class OrderDetail < ApplicationRecord
  include AASM

  STOCK_CONSUMED_STATUSES = %w[in_preparation ready served].freeze

  belongs_to :order, inverse_of: :order_details
  belongs_to :dish, optional: true, inverse_of: :order_details
  belongs_to :combo, optional: true, inverse_of: :order_details

  attr_accessor :stock_consumed

  before_validation :calculate_amounts
  before_destroy :prevent_changes_on_locked_record, prepend: true

  after_create :reopen_order_if_pending_detail
  after_update :reconcile_order_status, if: :saved_change_to_status?
  after_destroy :reconcile_order_status

  after_save_commit :recalculate_affected_order_totals
  after_destroy_commit :recalculate_order_total

  # Notificaciones en vivo al KDS. Se emiten después del commit para que el
  # cliente, al reconsultar el tablero, ya vea el estado nuevo. Un solo
  # `after_commit` cubre alta, edición y borrado: registrar el mismo método
  # en varias variantes `after_*_commit` hace que Rails lo deduplique.
  after_commit :broadcast_kds_refresh

  # Ciclo de vida del detalle:
  #
  #   pending ──start_preparation──▶ in_preparation ──mark_ready──▶ ready
  #      │                                │                        │
  #      │                                └────────serve───────────┴──▶ served
  #      └──cancel──▶ cancelled
  #
  # `start_preparation` exige que el servicio de preparación haya descontado
  # el stock (`stock_consumed`), por eso la guarda. Así nadie puede mover
  # el estado a mano sin pasar por `OrderDetails::StartPreparation`.
  aasm column: :status do
    state :pending, initial: true
    state :in_preparation
    state :ready
    state :served
    state :cancelled

    event :start_preparation do
      transitions from: :pending, to: :in_preparation, guard: :stock_consumed?
    end

    event :mark_ready do
      transitions from: :in_preparation, to: :ready
    end

    event :serve do
      transitions from: %i[in_preparation ready], to: :served
    end

    event :cancel do
      transitions from: :pending, to: :cancelled
    end
  end

  # Derivado de la máquina de estados: una sola fuente de verdad.
  STATUSES = aasm.states.map { |state| state.name.to_s }.freeze

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price, :subtotal,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validate :dish_xor_combo
  validate :source_must_be_kept, if: :source_reference_changed?
  validate :subtotal_equals_unit_price_times_quantity
  validate :order_must_accept_changes
  validate :preparation_must_consume_stock, on: :update
  validate :cancelled_only_from_pending, if: :will_save_change_to_status?
  validate :quantity_must_not_exceed_stock, on: :create

  def stock_consumed?
    !!stock_consumed
  end

  private

  def calculate_amounts
    if new_record? || will_save_change_to_dish_id? || will_save_change_to_combo_id?
      source = dish || combo
      self.unit_price = source.sale_price if source
    end

    self.subtotal = unit_price.to_d * quantity.to_i
  end

  def source_reference_changed?
    new_record? || will_save_change_to_dish_id? || will_save_change_to_combo_id?
  end

  def source_must_be_kept
    errors.add(:dish, "está descartado") if dish&.discarded?
    errors.add(:combo, "está descartado") if combo&.discarded?
  end

  def subtotal_equals_unit_price_times_quantity
    return if subtotal == unit_price.to_d * quantity.to_i

    errors.add(:subtotal, "debe ser igual al precio unitario por la cantidad")
  end

  def dish_xor_combo
    return if dish_id.present? ^ combo_id.present?

    errors.add(:base, "debe indicar exactamente un platillo o un combo")
  end

  # Una vez que el detalle entró a producción, la única escritura permitida
  # es el cambio de estado; y ese cambio lo valida AASM, no esta validación.
  def order_must_accept_changes
    if locked_order?
      errors.add(:base, "no se pueden modificar detalles de una orden pagada, cerrada o cancelada")
    elsif detail_changes_locked? && (changed - [ "status" ]).any?
      errors.add(:base, "el detalle ya está en preparación y no se puede modificar")
    end
  end

  def preparation_must_consume_stock
    return unless will_save_change_to_status? && status == "in_preparation"
    return if stock_consumed

    errors.add(:status, "debe marcarse a través del servicio de preparación")
  end

  def prevent_changes_on_locked_record
    return unless locked_order? || detail_changes_locked?

    errors.add(:base, "no se puede eliminar un detalle de una orden bloqueada o ya preparada")
    throw :abort
  end

  def detail_changes_locked?
    persisted? && STOCK_CONSUMED_STATUSES.include?(status_was)
  end

  def locked_order?
    affected_order_ids = [ order_id ]
    affected_order_ids << order_id_was if persisted? && will_save_change_to_order_id?

    Order.where(id: affected_order_ids.compact.uniq, status: Order::LOCKED_STATUSES).exists?
  end

  def recalculate_affected_order_totals
    order_ids = [ order_id ]
    previous_order_id = saved_change_to_order_id&.first
    order_ids << previous_order_id if previous_order_id

    recalculate_order_totals(order_ids)
  end

  def recalculate_order_total
    recalculate_order_totals([ order_id ])
  end

  def recalculate_order_totals(order_ids)
    Order.where(id: order_ids.compact.uniq).find_each(&:recalculate_totals!)
  end

  # Un detalle nuevo en una orden lista o servida reabre la orden: los
  # platillos agregados deben volver al KDS y bloquear el cobro hasta que
  # estén servidos.
  def reopen_order_if_pending_detail
    return unless pending?
    return unless order.ready? || order.served?

    order.reopen!
  end

  # Tras un cambio de estado o una baja de detalle, la orden puede haberse
  # quedado sin detalles activos o con todo servido. Reconciliamos su estado
  # para que nunca quede atascada.
  def reconcile_order_status
    order.reconcile_status!
  end

  def broadcast_kds_refresh
    KdsChannel.broadcast_refresh
  end

  def cancelled_only_from_pending
    return unless status == "cancelled"

    previous_status = status_was || "pending"
    return if previous_status == "pending"

    errors.add(:status, "solo se puede cancelar desde pendiente")
  end

  def quantity_must_not_exceed_stock
    return if quantity.nil? || quantity <= 0

    if dish&.type == "resale" && dish.stock.to_d < quantity
      errors.add(:quantity, "no puede exceder el stock disponible (#{dish.stock})")
    end
  end
end
