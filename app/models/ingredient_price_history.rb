# app/models/ingredient_price_history.rb
class IngredientPriceHistory < ApplicationRecord
  include ImmutableLedger

  ORIGINS = %w[purchase manual_adjustment].freeze

  belongs_to :ingredient, inverse_of: :ingredient_price_histories

  after_save_commit :recalculate_affected_dishes_costs
  after_destroy_commit :recalculate_ingredient_dishes_costs

  validates :base_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :effective_date, presence: true
  validates :origin, presence: true, length: { maximum: 30 }, inclusion: { in: ORIGINS }

  private

  def recalculate_affected_dishes_costs
    ingredient_ids = [ ingredient_id ]
    previous_ingredient_id = saved_change_to_ingredient_id&.first
    ingredient_ids << previous_ingredient_id if previous_ingredient_id

    recalculate_dishes_costs(ingredient_ids)
  end

  def recalculate_ingredient_dishes_costs
    recalculate_dishes_costs([ ingredient_id ])
  end

  def recalculate_dishes_costs(ingredient_ids)
    Dish.joins(:dish_ingredients)
        .where(dish_ingredients: { ingredient_id: ingredient_ids.compact.uniq })
        .where(type: "recipe")
        .distinct
        .find_each(&:recalculate_cost!)
  end
end
