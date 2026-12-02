# app/controllers/measures_controller.rb
class MeasuresController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @measures = pagy(Measure.order(:type, :name))
  end

  def show; end
end
