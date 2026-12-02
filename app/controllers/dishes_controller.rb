# app/controllers/dishes_controller.rb
class DishesController < ApplicationController
  load_and_authorize_resource

 def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Dish.with_discarded : Dish.kept
    scope = scope.with_attached_images

    @q = params[:q].to_s.strip
    if @q.present?
      scope = scope.where("name ILIKE :q OR category ILIKE :q", q: "%#{@q}%")
    end

    if params[:type].present? && Dish::TYPES.include?(params[:type])
      scope = scope.where(type: params[:type])
    end

    @pagy, @dishes = pagy(scope.order(:type, :name))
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

  def add_images
    files = Array(params.dig(:dish, :images)).reject(&:blank?)
    remaining = HasImages::MAX_IMAGES - @dish.image_count

    if files.empty?
      redirect_to edit_dish_path(@dish), alert: "Selecciona al menos una imagen para agregar."
    elsif files.size > remaining
      redirect_to edit_dish_path(@dish),
                  alert: "Solo puedes agregar #{remaining} imagen(es) más. El máximo es #{HasImages::MAX_IMAGES}."
    else
      @dish.images.attach(files)
      redirect_to edit_dish_path(@dish), notice: "Imágenes agregadas correctamente."
    end
  end

  def remove_image
    attachment = @dish.images_attachments.find(params[:image_id])
    attachment.purge
    redirect_to edit_dish_path(@dish), notice: "Imagen eliminada correctamente."
  end

  private

  def dish_params
    base = params.require(:dish).permit(
      :name, :category, :type, :cost, :notes,
      images: [],
      dish_ingredients_attributes: %i[id ingredient_id measure_id usable_quantity yield_pct _destroy],
      dish_combos_attributes: %i[id combo_id quantity _destroy]
    )

    # §24 (kardex ↔ stock): el stock es de solo lectura vía form en update.
    # Se modifica únicamente por:
    #   - Purchases::Create (resale_entry)
    #   - Purchases::Annul (reversión)
    #   - Orders::StartPreparation (resale_exit)
    #   - Wastes::Approve (merma)
    #   - StockMovements::Adjust (ajuste manual)
    #
    # En create (solo resale), se permite `stock` como valor inicial.
    if action_name == "create" && base[:type] == "resale"
      base[:stock] = params.dig(:dish, :stock) if params.dig(:dish, :stock).present?
      base[:stock_min] = params.dig(:dish, :stock_min) if params.dig(:dish, :stock_min).present?
    end

    # Fase 8: convertir yield_pct (porcentaje → fracción) sobre Hash, no
    
    if base[:dish_ingredients_attributes].present?
      base[:dish_ingredients_attributes] = base[:dish_ingredients_attributes].to_h.transform_values do |di|
        di[:yield_pct] = yield_pct_from_display(di[:yield_pct]) if di[:yield_pct].present?
        di
      end
    end

    base
  end

  def dish_params_with_initial_price
    dish_params.merge(sale_price: params.dig(:dish, :sale_price))
  end
end