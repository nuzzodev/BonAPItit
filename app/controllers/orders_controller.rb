class OrdersController < ApplicationController
  load_and_authorize_resource

  def index
    scope = visible_orders.includes(:customer, :user, order_details: %i[dish combo]).order(created_at: :desc)

    if params[:status].present? && Order::STATUSES.include?(params[:status])
      scope = scope.where(status: params[:status])
    end

    @orders = scope
    @status_filter = params[:status]
  end

  def show
    authorize! :read, @order
    @order = Order.includes(order_details: %i[dish combo]).find(@order.id)
    @order_detail = @order.order_details.build
    @dishes = Dish.kept.order(:name)
    @combos = Combo.kept.order(:name)
    @payment = @order.payments.build
    @payment_types = PaymentType.kept.order(:name)
  end

  def new
    @order = Order.new(customer_id: params[:customer_id])
    @customers = Customer.kept.order(:full_name)
  end

  def create
    @order.assign_attributes(status: "open", opened_at: Time.current)
    @order.user = current_user

    if @order.save
      redirect_to order_path(@order), notice: "Orden creada. Agrega platillos."
    else
      @customers = Customer.kept.order(:full_name)
      render :new, status: :unprocessable_entity
    end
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

  private

  def order_params
    params.require(:order).permit(:customer_id, :notes)
  end

  def visible_orders
    if current_user.role&.name == "Mesonero"
      Order.where(user_id: current_user.id)
    else
      Order.all
    end
  end
end