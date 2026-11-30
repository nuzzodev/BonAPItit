class CombosController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Combo.with_discarded : Combo.kept

    @q = params[:q].to_s.strip
    if @q.present?
      scope = scope.where("name ILIKE :q", q: "%#{@q}%")
    end

    @pagy, @combos = pagy(scope.order(:name))
  end

  def show; end

  def new
    @combo = Combo.new
    @combo.dish_combos.build
  end

  def create
    attrs = combo_params_with_initial_price
    @combo = Combo.new(attrs)

    if @combo.save
      redirect_to combos_path, notice: "Combo creado correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @combo.dish_combos.build if @combo.dish_combos.empty?
  end

  def update
    if @combo.update(combo_params)
      redirect_to combos_path, notice: "Combo actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @combo.discard
    redirect_to combos_path, notice: "Combo descartado."
  end

  def restore
    @combo = Combo.with_discarded.find(params[:id])
    authorize! :update, @combo
    @combo.undiscard
    redirect_to combos_path(show_discarded: true), notice: "Combo restaurado."
  end

  private

  def combo_params
    params.require(:combo).permit(
      :name, :notes,
      images: [],
      dish_combos_attributes: %i[id dish_id quantity _destroy]
    )
  end

  def combo_params_with_initial_price
    combo_params.merge(sale_price: params.dig(:combo, :sale_price))
  end
end