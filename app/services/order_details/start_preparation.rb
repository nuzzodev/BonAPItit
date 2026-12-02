# app/services/order_details/start_preparation.rb
class OrderDetails::StartPreparation < ApplicationService
  class InvalidStatusError < StandardError; end
  class InsufficientStockError < StandardError; end

  def initialize(order_detail:, created_by: nil)
    @order_detail = order_detail
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      detail = OrderDetail.lock.find(@order_detail.id)
      ensure_pending!(detail)
      ensure_order_open!(detail)

      ingredient_consumption, resale_consumption = build_consumption(detail)

      lock_ingredients!(ingredient_consumption)
      lock_dishes!(resale_consumption)

      apply_ingredient_consumption!(detail, ingredient_consumption)
      apply_resale_consumption!(detail, resale_consumption)

      detail.stock_consumed = true
      detail.start_preparation!

      transition_order_to_in_preparation!(detail.order)

      detail
    end
  end

  private

  def ensure_pending!(detail)
    return if detail.pending?

    raise InvalidStatusError, "el detalle no está pendiente de preparación"
  end

  def ensure_order_open!(detail)
    return unless detail.order.changes_locked?

    raise InvalidStatusError, "la orden no permite preparar detalles"
  end

  def build_consumption(detail)
    ingredients = Hash.new(0.to_d)
    resale_dishes = Hash.new(0.to_d)

    each_dish_consumption(detail) do |dish, quantity|
      if dish.type == "recipe"
        dish.dish_ingredients.includes(:measure, ingredient: :base_measure).each do |dish_ingredient|
          ingredients[dish_ingredient.ingredient_id] += dish_ingredient.base_quantity_required * quantity
        end
      else
        resale_dishes[dish.id] += quantity
      end
    end

    [ ingredients, resale_dishes ]
  end

  def each_dish_consumption(detail)
    if detail.dish
      yield detail.dish, detail.quantity.to_d
    else
      detail.combo.dish_combos.includes(:dish).find_each do |dish_combo|
        yield dish_combo.dish, detail.quantity.to_d * dish_combo.quantity.to_d
      end
    end
  end

  def lock_ingredients!(consumption)
    @locked_ingredients = Ingredient.where(id: consumption.keys)
                                    .order(:id)
                                    .lock
                                    .index_by(&:id)
  end

  def lock_dishes!(consumption)
    @locked_dishes = Dish.where(id: consumption.keys)
                         .order(:id)
                         .lock
                         .index_by(&:id)
  end

  def apply_ingredient_consumption!(detail, consumption)
    consumption.each do |ingredient_id, base_quantity|
      deduction = base_quantity.round(3)
      next if deduction.zero?

      ingredient = @locked_ingredients.fetch(ingredient_id)
      raise InsufficientStockError, "stock insuficiente de #{ingredient.name}" if ingredient.stock.to_d < deduction

      ingredient.update!(stock: ingredient.stock.to_d - deduction)
      create_consumption_movement(detail, ingredient, deduction)
    end
  end

  def apply_resale_consumption!(detail, consumption)
    consumption.each do |dish_id, quantity|
      deduction = quantity.round(3)
      next if deduction.zero?

      dish = @locked_dishes.fetch(dish_id)
      raise InsufficientStockError, "stock insuficiente de #{dish.name}" if dish.stock.to_d < deduction

      dish.update!(stock: dish.stock.to_d - deduction)
      create_resale_consumption_movement(detail, dish, deduction)
    end
  end

  def create_resale_consumption_movement(detail, dish, quantity)
    unit_cost = dish.cost.to_d

    StockMovement.create!(
      dish: dish,
      type: "resale_exit",
      quantity: -quantity,
      measure: unit_measure,
      base_quantity: -quantity,
      unit_cost_base: unit_cost,
      value: (quantity * unit_cost).round(2),
      reference: detail,
      date: Time.current,
      created_by: @created_by,
      notes: "Consumo por preparación (reventa)"
    )
  end

  def unit_measure
    @unit_measure ||= Measure.find_by!(type: "unit", is_base: true)
  end

  def create_consumption_movement(detail, ingredient, base_quantity)
    measure = ingredient.base_measure
    # base_quantity ya está expresada en la medida base del ingrediente, que
    # es la misma unidad del movimiento.
    quantity = base_quantity
    unit_cost_base = (ingredient.current_base_price || 0).to_d

    StockMovement.create!(
      ingredient: ingredient,
      type: "sale_consumption",
      quantity: -quantity,
      measure: measure,
      base_quantity: -base_quantity,
      unit_cost_base: unit_cost_base,
      value: (base_quantity * unit_cost_base).round(2),
      reference: detail,
      date: Time.current,
      created_by: @created_by,
      notes: "Consumo por preparación"
    )
  end

  def transition_order_to_in_preparation!(order)
    order.start_preparation! if order.open?
  end
end
