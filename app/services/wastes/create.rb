# app/services/wastes/create.rb
class Wastes::Create < ApplicationService
  class InvalidWasteError < StandardError; end

  def initialize(reported_by:, date: Time.current, type:, reason: nil,
                 ingredient: nil, dish: nil, measure:, quantity:)
    @reported_by = reported_by
    @date = date
    @type = type
    @reason = reason
    @ingredient = ingredient
    @dish = dish
    @measure = measure
    @quantity = quantity.to_d
  end

  def call
    ActiveRecord::Base.transaction do
      validate_item_xor!
      validate_measure_for_item!

      base_quantity = calculate_base_quantity
      unit_cost_base = calculate_unit_cost_base
      value = (base_quantity * unit_cost_base).round(2)

      Waste.create!(
        ingredient: @ingredient,
        dish: @dish,
        measure: @measure,
        quantity: @quantity,
        base_quantity: base_quantity,
        unit_cost_base: unit_cost_base,
        value: value,
        type: @type,
        reason: @reason,
        date: @date,
        status: "pending",
        reported_by: @reported_by
      )
    end
  end

  private

  def validate_item_xor!
    return if @ingredient.present? ^ @dish.present?

    raise InvalidWasteError, "debe indicar un ingrediente o un platillo de reventa, pero no ambos"
  end

  def validate_measure_for_item!
    if @dish.present?
      raise InvalidWasteError, "el platillo debe ser de reventa" unless @dish.type == "resale"
      raise InvalidWasteError, "la medida debe ser de tipo unidad para platillos de reventa" unless @measure.type == "unit"
    elsif @ingredient.present?
      base_type = @ingredient.base_measure&.type
      return if base_type.blank? || @measure.type == base_type

      raise InvalidWasteError, "la medida debe ser del mismo tipo que la medida base del ingrediente"
    end
  end

  def calculate_base_quantity
    measure_factor = @measure.factor_base.to_d
    base_factor = @ingredient&.base_measure&.factor_base&.to_d || 1.to_d
    return 0.to_d unless base_factor.positive?

    (@quantity * (measure_factor / base_factor)).round(6)
  end

  def calculate_unit_cost_base
    if @ingredient.present?
      (@ingredient.current_base_price || 0).to_d
    else
      @dish.cost.to_d
    end
  end
end
