# app/controllers/ingredients_controller.rb
class IngredientsController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Ingredient.with_discarded : Ingredient.kept
    @pagy, @ingredients = pagy(scope.includes(:base_measure).order(:name))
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
    base = params.require(:ingredient).permit(
      :name, :category, :base_measure_id, :stock_min,
      :perishable, :shelf_life_days
    )

    # §24 (kardex ↔ stock): el stock es de solo lectura vía form en update.
    # Se modifica únicamente por:
    #   - Purchases::Create (entrada de compra)
    #   - Purchases::Annul (reversión de compra)
    #   - StockMovements::Adjust (ajuste manual con justificación)
    #   - Wastes::Approve (merma)
    #   - Orders::StartPreparation (consumo)
    #
    # En create, se permite `stock` como valor inicial (no hay kardex previo).
    if action_name == "create" && params.dig(:ingredient, :stock).present?
      base[:stock] = params.dig(:ingredient, :stock)
    end

    base
  end
end