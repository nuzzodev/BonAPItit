# app/controllers/wastes_controller.rb
class WastesController < ApplicationController
  load_and_authorize_resource

  def index
    scope = @wastes.includes(:ingredient, :dish, :measure, :reported_by, :approved_by)
                   .order(date: :desc, created_at: :desc)

    unless can?(:approve, Waste)
      scope = scope.where(reported_by_id: current_user.id)
    end

    if params[:status].present? && Waste::STATUSES.include?(params[:status])
      scope = scope.where(status: params[:status])
    end

    if params[:type].present? && Waste::TYPES.include?(params[:type])
      scope = scope.where(type: params[:type])
    end

    @pagy, @wastes = pagy(scope)
  end

  def show; end

  def new
    @waste = Waste.new(date: Time.current, reported_by: current_user, status: "pending")
    load_form_collections
  end

  def create
    attrs = waste_params

    Wastes::Create.call(
      reported_by: current_user,
      date: attrs[:date].present? ? Date.parse(attrs[:date]) : Time.current,
      type: attrs[:type],
      reason: attrs[:reason],
      ingredient: attrs[:ingredient_id].present? ? Ingredient.find(attrs[:ingredient_id]) : nil,
      dish: attrs[:dish_id].present? ? Dish.find(attrs[:dish_id]) : nil,
      measure: Measure.find(attrs[:measure_id]),
      quantity: attrs[:quantity]
    )
    redirect_to wastes_path, notice: "Merma reportada. Pendiente de aprobación."
  rescue Wastes::Create::InvalidWasteError, ActiveRecord::RecordInvalid => e
    @waste = Waste.new
    load_form_collections
    flash.now[:alert] = e.respond_to?(:record) ? e.record.errors.full_messages.join(", ") : e.message
    render :new, status: :unprocessable_entity
  end

  def approve
    authorize! :approve, @waste
    Wastes::Approve.call(waste: @waste, approved_by: current_user)
    redirect_to wastes_path, notice: "Merma aprobada. Stock descontado."
  rescue Wastes::Approve::InvalidStatusError, Wastes::Approve::InsufficientStockError => e
    redirect_to wastes_path, alert: e.message
  end

  def reject
    authorize! :approve, @waste
    Wastes::Reject.call(waste: @waste, approved_by: current_user)
    redirect_to wastes_path, notice: "Merma rechazada."
  rescue Wastes::Reject::InvalidStatusError => e
    redirect_to wastes_path, alert: e.message
  end

  private

  def load_form_collections
    @ingredients = Ingredient.kept.includes(:base_measure).order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
  end

  def waste_params
    params.require(:waste).permit(
      :date, :type, :reason, :ingredient_id, :dish_id, :measure_id, :quantity
    )
  end
end