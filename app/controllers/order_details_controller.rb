# app/controllers/order_details_controller.rb
class OrderDetailsController < ApplicationController
  load_and_authorize_resource :order
  load_and_authorize_resource :order_detail, through: :order, except: [ :create_batch ]

  def create
    if @order_detail.save
      redirect_to order_path(@order), notice: "Platillo agregado."
    else
      redirect_to order_path(@order), alert: @order_detail.errors.full_messages.join(", ")
    end
  end

  def create_batch
    authorize! :create, OrderDetail

    details = normalize_batch_details(batch_params)

    OrderDetails::CreateBatch.call(
      order: @order,
      details: details,
      created_by: current_user
    )

    redirect_to order_path(@order), notice: "Detalles agregados a la orden."
  rescue OrderDetails::CreateBatch::InvalidOrderError,
         OrderDetails::CreateBatch::InvalidDetailsError => e
    redirect_to order_path(@order), alert: e.message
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
    redirect_to after_detail_action_path, notice: "Preparación iniciada."
  rescue OrderDetails::StartPreparation::InvalidStatusError, OrderDetails::StartPreparation::InsufficientStockError => e
    redirect_to after_detail_action_path, alert: e.message
  end

  def ready
    authorize! :mark_ready, @order_detail
    OrderDetails::Ready.call(order_detail: @order_detail, created_by: current_user)
    redirect_to after_detail_action_path, notice: "Platillo listo."
  rescue OrderDetails::Ready::InvalidStatusError => e
    redirect_to after_detail_action_path, alert: e.message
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

  # El cocinero trabaja en el tablero: tras mover un detalle se le devuelve
  # al KDS en lugar de sacarlo a la vista de la orden.
  def after_detail_action_path
    return kds_path if params[:return_to] == "kds"

    order_path(@order)
  end

  def order_detail_params
    params.require(:order_detail).permit(:dish_id, :combo_id, :quantity, :notes)
  end

  def batch_params
    params.require(:order).permit(
      order_details_attributes: %i[dish_id combo_id quantity notes]
    )[:order_details_attributes]
  end

  def normalize_batch_details(attributes_hash)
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
end
