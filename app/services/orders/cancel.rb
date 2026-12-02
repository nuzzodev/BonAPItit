# app/services/orders/cancel.rb
class Orders::Cancel < ApplicationService
  class InvalidStatusError < StandardError; end

  def initialize(order:, created_by: nil)
    @order = order
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      ensure_cancellable!(order)

      cancel_pending_details!(order)

      # `cancel!` valida la guarda `no_prepared_details?` y sella closed_at
      # dentro de la misma transición.
      order.cancel!

      order
    end
  end

  private

  def ensure_cancellable!(order)
    unless order.open?
      raise InvalidStatusError,
            "solo se puede cancelar una orden abierta (estado actual: #{order.status})"
    end

    prepared = order.order_details.where(status: OrderDetail::STOCK_CONSUMED_STATUSES).exists?
    return unless prepared

    raise InvalidStatusError, "no se puede cancelar: hay detalles ya preparados o servidos"
  end

  def cancel_pending_details!(order)
    order.order_details.where(status: "pending").find_each(&:cancel!)
    order.order_details.reload
  end
end
