class DishesController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Dish.with_discarded : Dish.kept
    @dishes = scope.order(:type, :name)
  end

  def show; end

  def new
    @dish = Dish.new(type: "recipe")
    @dish.dish_ingredients.build
  end

  def create
    attrs = dish_params_with_initial_price
    @dish = Dish.new(attrs)

    if @dish.save
      redirect_to dishes_path, notice: "Platillo creado correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @dish.dish_ingredients.build if @dish.dish_ingredients.empty?
  end

  def update
    if @dish.update(dish_params)
      redirect_to dishes_path, notice: "Platillo actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @dish.discard
    redirect_to dishes_path, notice: "Platillo descartado."
  end

  def restore
    @dish = Dish.with_discarded.find(params[:id])
    authorize! :update, @dish
    @dish.undiscard
    redirect_to dishes_path(show_discarded: true), notice: "Platillo restaurado."
  end

  private

  def dish_params
    attrs = params.require(:dish).permit(
      :name, :category, :type, :cost, :stock, :stock_min, :notes,
      dish_ingredients_attributes: %i[id ingredient_id measure_id usable_quantity yield_pct _destroy],
      dish_combos_attributes: %i[id combo_id quantity _destroy]
    )

    if attrs[:dish_ingredients_attributes].present?
      attrs[:dish_ingredients_attributes].each_value do |di|
        di[:yield_pct] = yield_pct_from_display(di[:yield_pct]) if di[:yield_pct].present?
      end
    end

    attrs
  end

  def dish_params_with_initial_price
    dish_params.merge(sale_price: params.dig(:dish, :sale_price))
  end
end