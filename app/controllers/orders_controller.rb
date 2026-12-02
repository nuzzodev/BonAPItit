# app/controllers/orders_controller.rb
class OrdersController < ApplicationController
  load_and_authorize_resource

  def index
    scope = visible_orders.includes(:customer, :user, order_details: %i[dish combo]).order(created_at: :desc)

    if params[:status].present? && Order::STATUSES.include?(params[:status])
      scope = scope.where(status: params[:status])
    end

    @pagy, @orders = pagy(scope)
    @status_filter = params[:status]
  end

  def show
    authorize! :read, @order
    @order = Order.includes(order_details: %i[dish combo]).find(@order.id)
    @dishes_by_category = Dish.kept.with_attached_images.where(type: "recipe").order(:category, :name).group_by(&:category)
    @resale_dishes = Dish.kept.with_attached_images.where(type: "resale").order(:name)
    @combos = Combo.kept.with_attached_images.order(:name)
  end

  def new
    @order = Order.new(customer_id: params[:customer_id])
    @order.order_details.build
    @new_customer = Customer.new
    @dishes_by_category = Dish.kept.with_attached_images.where(type: "recipe").order(:category, :name).group_by(&:category)
    @resale_dishes = Dish.kept.with_attached_images.where(type: "resale").order(:name)
    @combos = Combo.kept.with_attached_images.order(:name)
  end

  def create
    details = normalize_details(order_details_params)

    order = Orders::Create.call(
      user: current_user,
      order_params: order_params,
      details_params: details
    )

    redirect_to order_path(order), notice: "Orden creada correctamente."
  rescue Orders::Create::InvalidOrderError => e
    render_order_form_error(e.message)
  rescue ActiveRecord::RecordInvalid => e
    render_order_form_error(e.record.errors.full_messages.to_sentence)
  end

  def cancel
    Orders::Cancel.call(order: @order, created_by: current_user)
    redirect_to order_path(@order), notice: "Orden cancelada."
  rescue Orders::Cancel::InvalidStatusError => e
    redirect_to order_path(@order), alert: e.message
  end

  def serve_all
    authorize! :serve_all, @order
    OrderDetails::ServeAll.call(order: @order, created_by: current_user)
    redirect_to order_path(@order), notice: "Todos los platillos servidos."
  rescue OrderDetails::ServeAll::InvalidStatusError, OrderDetails::ServeAll::NoServableDetailsError => e
    redirect_to order_path(@order), alert: e.message
  end

  # La propina es parte de la orden, no del comprobante de pago. Se ajusta
  # antes de cobrar y recalcula el total sin tocar la tasa de IVA congelada.
  def update_tip
    tip = params[:tip].presence || 0

    if @order.update(tip: tip)
      redirect_to order_path(@order), notice: "Propina actualizada."
    else
      redirect_to order_path(@order), alert: @order.errors.full_messages.to_sentence
    end
  end

  private

  def render_order_form_error(message)
    @error_message = message
    @order = Order.new(order_params)
    @order.order_details.build
    @new_customer = Customer.new
    @dishes_by_category = Dish.kept.with_attached_images.where(type: "recipe").order(:category, :name).group_by(&:category)
    @resale_dishes = Dish.kept.with_attached_images.where(type: "resale").order(:name)
    @combos = Combo.kept.with_attached_images.order(:name)
    render :new, status: :unprocessable_entity
  end

  def order_params
    params.require(:order).permit(:customer_id, :notes)
  end

  def order_details_params
    params.require(:order).permit(
      order_details_attributes: %i[dish_id combo_id quantity notes]
    )[:order_details_attributes]
  end

  def normalize_details(attributes_hash)
    return [] if attributes_hash.blank?

    attributes_hash.values
      .reject { |d| d[:dish_id].blank? && d[:combo_id].blank? }
      .map do |d|
        {
          dish_id: d[:dish_id].presence,
          combo_id: d[:combo_id].presence,
          quantity: (d[:quantity].presence || 1).to_i,
          notes: d[:notes].presence
        }
      end
  end

  def visible_orders
    if current_user.role&.name == "Mesonero"
      Order.where(user_id: current_user.id)
    else
      Order.all
    end
  end
end
