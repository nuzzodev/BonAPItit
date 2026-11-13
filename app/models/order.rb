class Order < ApplicationRecord
  STATUSES = %w[open in_preparation ready served paid cancelled].freeze
  LOCKED_STATUSES = %w[paid cancelled].freeze
  

  belongs_to :customer, optional: true, inverse_of: :orders
  belongs_to :user, inverse_of: :orders

  has_many :order_details, inverse_of: :order
  has_many :payments, inverse_of: :order
  has_many :payment_details, through: :payments

  accepts_nested_attributes_for :order_details, allow_destroy: true, reject_if: :all_blank
  before_validation :calculate_totals

  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validates :opened_at, presence: true
  validates :subtotal, :tax, :tip, :total,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :total_equals_subtotal_plus_tax_and_tip

  def changes_locked?
    LOCKED_STATUSES.include?(status)
  end

  def recalculate_totals!
    order_details.reload
    calculate_totals
    save!
  end

  # §11 (revisado): la tasa de impuesto vive en Settings y se aplica
  # en `calculate_totals` para que la factura muestre subtotal + tax + total
  # desde la creación. `Orders::Pay` re-aplica el tax al cobrar (por si
  # la tasa cambió entre la creación y el pago).
  def tax_rate
    raw = Setting.find_by(key: "tax_rate")&.value
    raw.present? ? raw.to_d : 0.to_d
  end

  private

  def calculate_totals
    self.subtotal = order_details.reject(&:marked_for_destruction?)
                                .reject { |detail| detail.status == "cancelled" }
                                .sum { |detail| detail.subtotal.to_d }

    # Tax calculado al vuelo con la tasa vigente en Settings.
    self.tax = (subtotal.to_d * tax_rate).round(2)

    self.tip = 0.to_d if tip.blank?
    self.total = subtotal + tax + tip
  end

  def total_equals_subtotal_plus_tax_and_tip
    return if total == subtotal + tax + tip

    errors.add(:total, "debe ser igual al subtotal más el impuesto y la propina")
  end
end