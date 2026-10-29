class DishIngredient < ApplicationRecord
  belongs_to :dish, inverse_of: :dish_ingredients
  belongs_to :ingredient, inverse_of: :dish_ingredients
  belongs_to :measure, inverse_of: :dish_ingredients

  validates :usable_quantity, presence: true, numericality: { greater_than: 0 }
  validates :yield_pct, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 1 }
  validates :ingredient_id, uniqueness: { scope: :dish_id }
end
