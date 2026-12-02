# app/services/order_details/ready.rb
class OrderDetails::Ready < ApplicationService
  class InvalidStatusError < StandardError; end

  def initialize(order_detail:, created_by: nil)
    @order_detail = order_detail
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      detail = OrderDetail.lock.find(@order_detail.id)
      ensure_in_preparation!(detail)
      ensure_order_not_locked!(detail)

      detail.mark_ready!

      transition_order_to_ready!(detail.order)

      detail
    end
  end

  private

  def ensure_in_preparation!(detail)
    return if detail.in_preparation?

    raise InvalidStatusError, "el detalle no está en preparación"
  end

  def ensure_order_not_locked!(detail)
    return unless detail.order.changes_locked?

    raise InvalidStatusError, "la orden no permite marcar detalles como listos"
  end

  def transition_order_to_ready!(order)
    order.mark_ready! if order.may_mark_ready?
  end
end
