class OrderDetail < ApplicationRecord
  belongs_to :order, inverse_of: :order_details
  belongs_to :dish, optional: true, inverse_of: :order_details
  belongs_to :combo, optional: true, inverse_of: :order_details

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price, :unit_cost, :subtotal,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :status, length: { maximum: 30 }
  validate :dish_xor_combo

  private

  def dish_xor_combo
    return if dish_id.present? ^ combo_id.present?

    errors.add(:base, "debe indicar exactamente un platillo o un combo")
  end
end
