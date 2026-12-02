# app/models/dish_ingredient.rb
class DishIngredient < ApplicationRecord
  audited associated_with: :dish

  belongs_to :dish, inverse_of: :dish_ingredients
  belongs_to :ingredient, inverse_of: :dish_ingredients
  belongs_to :measure, inverse_of: :dish_ingredients

  before_update :prevent_changes_on_sold_dish
  before_destroy :prevent_destroy_on_sold_dish

  after_save_commit :recalculate_affected_dish_costs
  after_destroy_commit :recalculate_dish_cost

  validates :usable_quantity, presence: true, numericality: { greater_than: 0 }
  validates :yield_pct, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 1 }
  validates :ingredient_id, uniqueness: { scope: :dish_id }
  validate :ingredient_must_be_kept, if: :ingredient_reference_changed?
  validate :measure_must_match_ingredient_base_measure_type

  def base_quantity_required
    return 0.to_d if ingredient.nil? || measure.nil? || ingredient.base_measure.nil?

    measure_factor = measure.factor_base.to_d
    base_factor = ingredient.base_measure.factor_base.to_d
    return 0.to_d if measure_factor.zero? || base_factor.zero?
    return 0.to_d unless measure.type == ingredient.base_measure.type
    return 0.to_d if yield_pct.to_d <= 0

    usable_quantity.to_d * (measure_factor / base_factor) / yield_pct.to_d
  end

  def calculated_cost
    return 0.to_d if ingredient.nil? || ingredient.discarded?

    base_quantity_required * ingredient.current_base_price.to_d
  end

  private

  def ingredient_reference_changed?
    new_record? || will_save_change_to_ingredient_id?
  end

  def ingredient_must_be_kept
    errors.add(:ingredient, "está descartado") if ingredient&.discarded?
  end

  def measure_must_match_ingredient_base_measure_type
    return if measure.nil? || ingredient&.base_measure.nil?
    return if measure.type == ingredient.base_measure.type

    errors.add(:measure, "debe ser del mismo tipo que la medida base del ingrediente")
  end

  def prevent_changes_on_sold_dish
    return if dish.nil? || !dish.sold?

    errors.add(:base, "no se puede modificar un ingrediente de un plato que ya se vendió")
    throw :abort
  end

  def prevent_destroy_on_sold_dish
    return if dish.nil? || !dish.sold?

    errors.add(:base, "no se puede eliminar un ingrediente de un plato que ya se vendió")
    throw :abort
  end

  def recalculate_affected_dish_costs
    dish_ids = [ dish_id ]
    previous_dish_id = saved_change_to_dish_id&.first
    dish_ids << previous_dish_id if previous_dish_id

    recalculate_dish_costs(dish_ids)
  end

  def recalculate_dish_cost
    recalculate_dish_costs([ dish_id ])
  end

  def recalculate_dish_costs(dish_ids)
    Dish.where(id: dish_ids.compact.uniq).find_each(&:recalculate_cost!)
  end
end