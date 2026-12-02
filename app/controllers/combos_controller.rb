# app/controllers/combos_controller.rb
class CombosController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Combo.with_discarded : Combo.kept
    scope = scope.with_attached_images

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

  def add_images
    files = Array(params.dig(:combo, :images)).reject(&:blank?)
    remaining = HasImages::MAX_IMAGES - @combo.image_count

    if files.empty?
      redirect_to edit_combo_path(@combo), alert: "Selecciona al menos una imagen para agregar."
    elsif files.size > remaining
      redirect_to edit_combo_path(@combo),
                  alert: "Solo puedes agregar #{remaining} imagen(es) más. El máximo es #{HasImages::MAX_IMAGES}."
    else
      @combo.images.attach(files)
      redirect_to edit_combo_path(@combo), notice: "Imágenes agregadas correctamente."
    end
  end

  def remove_image
    attachment = @combo.images_attachments.find(params[:image_id])
    attachment.purge
    redirect_to edit_combo_path(@combo), notice: "Imagen eliminada correctamente."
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