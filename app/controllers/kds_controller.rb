class KdsController < ApplicationController
  def index
    authorize! :read, :kds

    # Solo detalles activos en cocina
    @pending_details = active_details.where(status: "pending").order(created_at: :asc)
    @in_preparation_details = active_details.where(status: "in_preparation").order(updated_at: :asc)
    @ready_details = active_details.where(status: "ready").order(updated_at: :asc)

    # Para polling: si es request de frame, no renderiza layout
    render layout: false if turbo_frame_request?
  end

  def board
    authorize! :read, :kds
    @pending_details = active_details.where(status: "pending").order(created_at: :asc)
    @in_preparation_details = active_details.where(status: "in_preparation").order(updated_at: :asc)
    @ready_details = active_details.where(status: "ready").order(updated_at: :asc)

    render partial: "board", layout: false
  end

  private

  def active_details
    OrderDetail.joins(:order)
               .where(orders: { status: %w[open in_preparation ready] })
               .where.not(status: "cancelled")
               .includes(:order, :dish, :combo)
  end
end