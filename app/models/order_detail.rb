class OrderDetail < ApplicationRecord
  belongs_to :order, inverse_of: :order_details
  belongs_to :dish, optional: true, inverse_of: :order_details
  belongs_to :combo, optional: true, inverse_of: :order_details

  before_validation :calculate_amounts

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price, :subtotal,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :status, length: { maximum: 30 }
  validate :dish_xor_combo
  validate :source_must_be_kept, if: :source_reference_changed?
  validate :subtotal_equals_unit_price_times_quantity

  private

  def calculate_amounts
    source = dish || combo
    self.unit_price = source.sale_price if source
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
end
