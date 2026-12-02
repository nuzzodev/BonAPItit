# app/models/sale_price_history.rb
class SalePriceHistory < ApplicationRecord
  include ImmutableLedger

  belongs_to :dish, optional: true, inverse_of: :sale_price_histories
  belongs_to :combo, optional: true, inverse_of: :sale_price_histories
  belongs_to :changed_by, class_name: "User", optional: true, inverse_of: :sale_price_histories

  validates :new_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :date, presence: true
  validate :dish_xor_combo

  private

  def dish_xor_combo
    return if dish_id.present? ^ combo_id.present?

    errors.add(:base, "debe indicar exactamente un platillo o un combo")
  end
end
