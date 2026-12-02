# app/controllers/kds_controller.rb
class KdsController < ApplicationController
  def index
    authorize! :read, :kds

    # Solo detalles activos en cocina
    @pending_details = active_details.pending.order(created_at: :asc)
    @in_preparation_details = active_details.in_preparation.order(updated_at: :asc)
    @ready_details = active_details.ready.order(updated_at: :asc)

    # Para polling: si es request de frame, no renderiza layout
    render layout: false if turbo_frame_request?
  end

  def board
    authorize! :read, :kds
    @pending_details = active_details.pending.order(created_at: :asc)
    @in_preparation_details = active_details.in_preparation.order(updated_at: :asc)
    @ready_details = active_details.ready.order(updated_at: :asc)

    render partial: "board", layout: false
  end

  private

  def active_details
    # Se incluyen las órdenes `served` para no ocultar detalles pendientes
    # heredados de datos viejos; las columnas filtran por estado del detalle,
    # así que los servidos no se muestran.
    OrderDetail.joins(:order)
               .where(orders: { status: Order::IN_PROGRESS_STATUSES })
               .where.not(status: "cancelled")
               .includes(:order, :dish, :combo)
  end
end
