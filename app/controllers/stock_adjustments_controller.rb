class StockAdjustmentsController < ApplicationController
  def new
    authorize! :create, StockMovement

    @ingredients = Ingredient.kept.order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
  end

  def create
    authorize! :create, StockMovement

    ingredient = params[:item_type] == "ingredient" && params[:ingredient_id].present? ? Ingredient.find(params[:ingredient_id]) : nil
    dish = params[:item_type] == "dish" && params[:dish_id].present? ? Dish.find(params[:dish_id]) : nil
    measure = Measure.find(params[:measure_id])

    StockMovements::Adjust.call(
      ingredient: ingredient,
      dish: dish,
      measure: measure,
      quantity: params[:quantity].to_d,
      reason: params[:reason],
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
end