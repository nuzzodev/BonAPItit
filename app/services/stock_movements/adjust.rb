# app/services/stock_movements/adjust.rb
class StockMovements::Adjust < ApplicationService
  class InvalidAdjustmentError < StandardError; end
  class InsufficientStockError < StandardError; end

  def initialize(ingredient: nil, dish: nil, measure:, quantity:, reason:, created_by:, date: Time.current)
    @ingredient = ingredient
    @dish = dish
    @measure = measure
    @quantity = quantity.to_d
    @reason = reason
    @created_by = created_by
    @date = date
  end

  def call
    ActiveRecord::Base.transaction do
      validate_item_xor!
      validate_quantity!
      validate_reason!
      validate_measure_for_item!

      if @ingredient.present?
        adjust_ingredient!
      else
        adjust_dish!
      end
    end
  end

  private

  def validate_item_xor!
    return if @ingredient.present? ^ @dish.present?

    raise InvalidAdjustmentError, "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  def validate_quantity!
    return unless @quantity.zero?

    raise InvalidAdjustmentError, "la cantidad del ajuste no puede ser cero"
  end

  def validate_reason!
    return if @reason.present?

    raise InvalidAdjustmentError, "debe indicar una justificación para el ajuste"
  end

  def validate_measure_for_item!
    if @dish.present?
      raise InvalidAdjustmentError, "el platillo debe ser de reventa" unless @dish.type == "resale"
      raise InvalidAdjustmentError, "la medida debe ser de tipo unidad para platillos de reventa" unless @measure.type == "unit"
    elsif @ingredient.present?
      base_type = @ingredient.base_measure&.type
      return if base_type.blank? || @measure.type == base_type

      raise InvalidAdjustmentError, "la medida debe ser del mismo tipo que la medida base del ingrediente"
    end
  end

  def adjust_ingredient!
    ingredient = Ingredient.lock.find(@ingredient.id)

    base_quantity = (@quantity * conversion_factor(ingredient)).round(6)
    unit_cost_base = (ingredient.current_base_price || 0).to_d

    if base_quantity.negative? && ingredient.stock.to_d < base_quantity.abs
      raise InsufficientStockError, "stock insuficiente de #{ingredient.name} para ajuste negativo"
    end

    ingredient.update!(stock: ingredient.stock.to_d + base_quantity)

    create_movement!(
      item: ingredient,
      base_quantity: base_quantity,
      unit_cost_base: unit_cost_base
    )
  end

  def adjust_dish!
    dish = Dish.lock.find(@dish.id)

    base_quantity = (@quantity * conversion_factor(nil)).round(6)
    unit_cost_base = dish.cost.to_d

    if base_quantity.negative? && dish.stock.to_d < base_quantity.abs
      raise InsufficientStockError, "stock insuficiente de #{dish.name} para ajuste negativo"
    end

    dish.update!(stock: dish.stock.to_d + base_quantity)

    create_movement!(
      item: dish,
      base_quantity: base_quantity,
      unit_cost_base: unit_cost_base
    )
  end

  # Convierte la cantidad del ajuste a la medida base del ingrediente. Los
  # platillos de reventa siempre se llevan en unidades.
  def conversion_factor(ingredient)
    measure_factor = @measure.factor_base.to_d
    base_factor = ingredient&.base_measure&.factor_base&.to_d || 1.to_d
    return 0.to_d unless base_factor.positive?

    measure_factor / base_factor
  end

  def create_movement!(item:, base_quantity:, unit_cost_base:)
    attributes = {
      type: base_quantity.positive? ? "adjustment_positive" : "adjustment_negative",
      quantity: @quantity,
      measure: @measure,
      base_quantity: base_quantity,
      unit_cost_base: unit_cost_base,
      value: (base_quantity.abs * unit_cost_base).round(2),
      reference: nil,
      date: @date,
      created_by: @created_by,
      notes: "Ajuste manual: #{@reason}"
    }
    attributes[item.is_a?(Ingredient) ? :ingredient : :dish] = item

    StockMovement.create!(attributes)
  end
end
