class MeasuresController < ApplicationController
  load_and_authorize_resource

  def index
    @measures = Measure.order(:type, :name)
  end

  def show; end

  def new; end

  def create
    if @measure.save
      redirect_to measures_path, notice: "Medida creada correctamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @measure.update(measure_params)
      redirect_to measures_path, notice: "Medida actualizada correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def measure_params
    params.require(:measure).permit(:name, :abbreviation, :type, :factor_base, :is_base)
  end
end