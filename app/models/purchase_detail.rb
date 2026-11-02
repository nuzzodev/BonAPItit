class PurchaseDetail < ApplicationRecord
  belongs_to :purchase, inverse_of: :purchase_details
  belongs_to :ingredient, inverse_of: :purchase_details
  belongs_to :measure, inverse_of: :purchase_details

  after_create :create_ingredient_price_history

  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_purchase, :unit_cost_base,
            presence: true, numericality: { greater_than_or_equal_to: 0 }

  private

  def create_ingredient_price_history
    IngredientPriceHistory.create!(
      ingredient: ingredient,
      base_price: unit_cost_base,
      effective_date: purchase.date,
      origin: "purchase",
      reference_id: id
    )
  end
end
