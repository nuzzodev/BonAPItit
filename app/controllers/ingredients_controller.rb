class IngredientsController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Ingredient.with_discarded : Ingredient.kept
    @ingredients = scope.includes(:base_measure).order(:name)
  end

  def show; end

  def new; end

  def create
    if @ingredient.save
      redirect_to ingredients_path, notice: "Ingrediente creado correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @ingredient.update(ingredient_params)
      redirect_to ingredients_path, notice: "Ingrediente actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @ingredient.discard
    redirect_to ingredients_path, notice: "Ingrediente descartado."
  end

  def restore
    @ingredient = Ingredient.with_discarded.find(params[:id])
    authorize! :update, @ingredient
    @ingredient.undiscard
    redirect_to ingredients_path(show_discarded: true), notice: "Ingrediente restaurado."
  end

  private

  def ingredient_params
    params.require(:ingredient).permit(
      :name, :category, :base_measure_id, :stock, :stock_min,
      :perishable, :shelf_life_days
    )
  end
end