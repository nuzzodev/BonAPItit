# app/services/order_details/cancel.rb
class OrderDetails::Cancel < ApplicationService
  class InvalidStatusError < StandardError; end

  def initialize(order_detail:, created_by: nil)
    @order_detail = order_detail
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      detail = OrderDetail.lock.find(@order_detail.id)
      ensure_cancellable!(detail)
      ensure_order_not_locked!(detail)

      detail.cancel!

      detail.order.recalculate_totals!

      detail
    end
  end

  private

  def ensure_cancellable!(detail)
    return if detail.pending?

    raise InvalidStatusError, "solo se puede cancelar un detalle pendiente (estado actual: #{detail.status})"
  end

  def ensure_order_not_locked!(detail)
    return unless detail.order.changes_locked?

    raise InvalidStatusError, "la orden no permite cancelar detalles"
  end
end
