# app/models/ingredient.rb
class Ingredient < ApplicationRecord
  include Discard::Model
  audited

  belongs_to :base_measure, class_name: "Measure", inverse_of: :ingredients

  has_many :dish_ingredients, inverse_of: :ingredient
  has_many :dishes, through: :dish_ingredients
  has_many :ingredient_price_histories, inverse_of: :ingredient
  has_many :purchase_details, inverse_of: :ingredient
  has_many :stock_movements, inverse_of: :ingredient
  has_many :wastes, inverse_of: :ingredient

  after_update_commit :recalculate_dishes_costs, if: :cost_affecting_change?

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :stock, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :perishable, inclusion: { in: [ true, false ] }

  def current_base_price
    IngredientPriceHistory.where(ingredient_id: id)
      .order(effective_date: :desc, created_at: :desc)
      .pick(:base_price)
  end

  private

  def cost_affecting_change?
    saved_change_to_discarded_at? || saved_change_to_base_measure_id?
  end

  def recalculate_dishes_costs
    Dish.joins(:dish_ingredients)
        .where(dish_ingredients: { ingredient_id: id })
        .where(type: "recipe")
        .distinct
        .find_each(&:recalculate_cost!)
  end
end