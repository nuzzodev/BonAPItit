# app/services/wastes/approve.rb
class Wastes::Approve < ApplicationService
  class InvalidStatusError < StandardError; end
  class InsufficientStockError < StandardError; end

  def initialize(waste:, approved_by:)
    @waste = waste
    @approved_by = approved_by
  end

  def call
    ActiveRecord::Base.transaction do
      waste = Waste.lock.find(@waste.id)
      ensure_pending!(waste)

      if waste.ingredient_id.present?
        approve_ingredient_waste!(waste)
      else
        approve_dish_waste!(waste)
      end

      waste.update!(status: "approved", approved_by: @approved_by)

      waste
    end
  end

  private

  def ensure_pending!(waste)
    return if waste.status == "pending"

    raise InvalidStatusError, "la merma no está pendiente de aprobación"
  end

  def approve_ingredient_waste!(waste)
    ingredient = Ingredient.lock.find(waste.ingredient_id)

    if ingredient.stock.to_d < waste.base_quantity.to_d
      raise InsufficientStockError, "stock insuficiente de #{ingredient.name}"
    end

    ingredient.update!(stock: ingredient.stock.to_d - waste.base_quantity.to_d)

    StockMovement.create!(
      ingredient: ingredient,
      type: "waste",
      quantity: -waste.quantity,
      measure: waste.measure,
      base_quantity: -waste.base_quantity,
      unit_cost_base: waste.unit_cost_base,
      value: waste.value,
      reference: waste,
      date: waste.date,
      created_by: @approved_by,
      notes: "Merma aprobada (#{waste.type})"
    )
  end

  def approve_dish_waste!(waste)
    dish = Dish.lock.find(waste.dish_id)

    if dish.stock.to_d < waste.base_quantity.to_d
      raise InsufficientStockError, "stock insuficiente de #{dish.name}"
    end

    dish.update!(stock: dish.stock.to_d - waste.base_quantity.to_d)

    StockMovement.create!(
      dish: dish,
      type: "waste",
      quantity: -waste.quantity,
      measure: waste.measure,
      base_quantity: -waste.base_quantity,
      unit_cost_base: waste.unit_cost_base,
      value: waste.value,
      reference: waste,
      date: waste.date,
      created_by: @approved_by,
      notes: "Merma aprobada (#{waste.type})"
    )
  end
end