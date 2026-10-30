class Order < ApplicationRecord
  STATUSES = %w[open in_preparation served paid closed cancelled].freeze

  belongs_to :customer, optional: true, inverse_of: :orders
  belongs_to :user, inverse_of: :orders

  has_many :order_details, inverse_of: :order
  has_many :payment_details, inverse_of: :order

  before_validation :calculate_totals

  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validates :opened_at, presence: true
  validates :subtotal, :tax, :tip, :total,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :total_equals_subtotal_plus_tax

  private

  def calculate_totals
    self.subtotal = order_details.reject(&:marked_for_destruction?).sum { |detail| detail.subtotal.to_d }
    self.tax = 0.to_d if tax.blank?
    self.total = subtotal + tax
  end

  def total_equals_subtotal_plus_tax
    return if total == subtotal + tax

    errors.add(:total, "debe ser igual al subtotal más el impuesto")
  end
end
