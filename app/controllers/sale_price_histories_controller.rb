# app/controllers/sale_price_histories_controller.rb
class SalePriceHistoriesController < ApplicationController
  def new
    @dish = Dish.find_by(id: params[:dish_id])
    @combo = Combo.find_by(id: params[:combo_id])
    authorize! :manage, (@dish || @combo)
    @sale_price_history = SalePriceHistory.new
  end

  def create
    attrs = sale_price_params
    dish = Dish.find_by(id: attrs[:dish_id])
    combo = Combo.find_by(id: attrs[:combo_id])
    authorize! :manage, (dish || combo)

    SalePriceHistories::Create.call(
      dish: dish,
      combo: combo,
      new_price: attrs[:new_price],
      reason: attrs[:reason],
      changed_by: current_user
    )

    redirect_to(dish ? dish_path(dish) : combo_path(combo), notice: "Precio actualizado.")
  rescue SalePriceHistories::Create::InvalidPriceError => e
    redirect_to(dish ? dish_path(dish) : combo_path(combo), alert: e.message)
  end

  private

  def sale_price_params
    params.permit(:dish_id, :combo_id, :new_price, :reason)
  end
end