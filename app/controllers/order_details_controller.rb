class OrderDetailsController < ApplicationController
  load_and_authorize_resource :order
  load_and_authorize_resource :order_detail, through: :order

  def create
    if @order_detail.save
      redirect_to order_path(@order), notice: "Platillo agregado."
    else
      redirect_to order_path(@order), alert: @order_detail.errors.full_messages.join(", ")
    end
  end

  def destroy
    if @order_detail.destroy
      redirect_to order_path(@order), notice: "Platillo eliminado."
    else
      redirect_to order_path(@order), alert: "No se pudo eliminar."
    end
  end

  def start_preparation
    authorize! :start_preparation, @order_detail
    OrderDetails::StartPreparation.call(order_detail: @order_detail, created_by: current_user)
    redirect_to order_path(@order), notice: "Preparación iniciada."
  rescue OrderDetails::StartPreparation::InvalidStatusError, OrderDetails::StartPreparation::InsufficientStockError => e
    redirect_to order_path(@order), alert: e.message
  end

  def ready
    authorize! :mark_ready, @order_detail
    OrderDetails::Ready.call(order_detail: @order_detail, created_by: current_user)
    redirect_to order_path(@order), notice: "Platillo listo."
  rescue OrderDetails::Ready::InvalidStatusError => e
    redirect_to order_path(@order), alert: e.message
  end

  def serve
    authorize! :serve, @order_detail
    OrderDetails::Serve.call(order_detail: @order_detail, created_by: current_user)
    redirect_to order_path(@order), notice: "Platillo servido."
  rescue OrderDetails::Serve::InvalidStatusError => e
    redirect_to order_path(@order), alert: e.message
  end

  def cancel
    authorize! :cancel, @order_detail
    OrderDetails::Cancel.call(order_detail: @order_detail, created_by: current_user)
    redirect_to order_path(@order), notice: "Platillo cancelado."
  rescue OrderDetails::Cancel::InvalidStatusError => e
    redirect_to order_path(@order), alert: e.message
  end

  private

  def order_detail_params
    params.require(:order_detail).permit(:dish_id, :combo_id, :quantity, :notes)
  end
end