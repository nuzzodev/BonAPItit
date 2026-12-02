# app/services/order_details/serve.rb
class OrderDetails::Serve < ApplicationService
  class InvalidStatusError < StandardError; end

  SERVABLE_STATUSES = %w[in_preparation ready].freeze

  def initialize(order_detail:, created_by: nil)
    @order_detail = order_detail
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      detail = OrderDetail.lock.find(@order_detail.id)
      ensure_servable!(detail)
      ensure_order_not_locked!(detail)

      detail.serve!

      transition_order_to_served!(detail.order)

      detail
    end
  end

  private

  def ensure_servable!(detail)
    return if detail.in_preparation? || detail.ready?

    raise InvalidStatusError, "el detalle no puede servirse desde el estado #{detail.status}"
  end

  def ensure_order_not_locked!(detail)
    return unless detail.order.changes_locked?

    raise InvalidStatusError, "la orden no permite servir detalles"
  end

  def transition_order_to_served!(order)
    order.serve! if order.may_serve?
  end
end
