class WastesController < ApplicationController
  load_and_authorize_resource

  def index
    scope = @wastes.includes(:ingredient, :dish, :measure, :reported_by, :approved_by)
                   .order(date: :desc, created_at: :desc)

    # Filtro por rol: si no puede aprobar, solo ve las suyas
    unless can?(:approve, Waste)
      scope = scope.where(reported_by_id: current_user.id)
    end

    if params[:status].present? && Waste::STATUSES.include?(params[:status])
      scope = scope.where(status: params[:status])
    end

    if params[:type].present? && Waste::TYPES.include?(params[:type])
      scope = scope.where(type: params[:type])
    end

    @wastes = scope
  end

  def show; end

  def new
    @waste = Waste.new(date: Time.current, reported_by: current_user, status: "pending")
    @ingredients = Ingredient.kept.order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
  end

  def create
  Wastes::Create.call(
    reported_by: current_user,
    date: params.dig(:waste, :date).present? ? Date.parse(params.dig(:waste, :date)) : Time.current,
    type: params.dig(:waste, :type),
    reason: params.dig(:waste, :reason),
    ingredient: params.dig(:waste, :ingredient_id).present? ? Ingredient.find(params.dig(:waste, :ingredient_id)) : nil,
    dish: params.dig(:waste, :dish_id).present? ? Dish.find(params.dig(:waste, :dish_id)) : nil,
    measure: Measure.find(params.dig(:waste, :measure_id)),
    quantity: params.dig(:waste, :quantity)
  )
  redirect_to wastes_path, notice: "Merma reportada. Pendiente de aprobación."
rescue Wastes::Create::InvalidWasteError, ActiveRecord::RecordInvalid => e
  @waste = Waste.new
  @ingredients = Ingredient.kept.order(:name)
  @dishes = Dish.kept.where(type: "resale").order(:name)
  @measures = Measure.order(:type, :name)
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
end