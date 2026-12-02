# app/controllers/stock_movements_controller.rb
class StockMovementsController < ApplicationController
  def index
    authorize! :read, StockMovement

    scope = StockMovement.includes(:ingredient, :dish, :measure, :created_by)
                         .order(date: :desc, created_at: :desc)

    if params[:item_type].present? && params[:item_id].present?
      case params[:item_type]
      when "ingredient"
        scope = scope.where(ingredient_id: params[:item_id])
      when "dish"
        scope = scope.where(dish_id: params[:item_id])
      end
    end

    if params[:movement_type].present? && StockMovement::TYPES.include?(params[:movement_type])
      scope = scope.where(type: params[:movement_type])
    end

    if params[:from].present?
      scope = scope.where("date >= ?", Date.parse(params[:from]).beginning_of_day)
    end

    if params[:to].present?
      scope = scope.where("date <= ?", Date.parse(params[:to]).end_of_day)
    end

    @pagy, @movements = pagy(scope, limit: 50)
    @ingredients = Ingredient.kept.order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
  end
end