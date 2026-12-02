# app/controllers/stock_adjustments_controller.rb
class StockAdjustmentsController < ApplicationController
  def new
    authorize! :create, StockMovement

    @ingredients = Ingredient.kept.order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
  end

  def create
    authorize! :create, StockMovement

    attrs = adjustment_params
    ingredient = attrs[:item_type] == "ingredient" && attrs[:ingredient_id].present? ? Ingredient.find(attrs[:ingredient_id]) : nil
    dish = attrs[:item_type] == "dish" && attrs[:dish_id].present? ? Dish.find(attrs[:dish_id]) : nil
    measure = Measure.find(attrs[:measure_id])

    StockMovements::Adjust.call(
      ingredient: ingredient,
      dish: dish,
      measure: measure,
      quantity: attrs[:quantity].to_d,
      reason: attrs[:reason],
      created_by: current_user,
      date: Time.current
    )

    redirect_to stock_movements_path, notice: "Ajuste registrado correctamente."
  rescue StockMovements::Adjust::InvalidAdjustmentError, StockMovements::Adjust::InsufficientStockError => e
    @ingredients = Ingredient.kept.order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end

  private

  def adjustment_params
    params.permit(:item_type, :ingredient_id, :dish_id, :measure_id, :quantity, :reason)
  end
end