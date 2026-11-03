class OrderDetails::Serve < ApplicationService
  class InvalidStatusError < StandardError; end

  SERVABLE_STATUSES = %w[in_preparation ready].freeze
  NON_BLOCKING_STATUSES = %w[served cancelled].freeze

  def initialize(order_detail:, created_by: nil)
    @order_detail = order_detail
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      detail = OrderDetail.lock.find(@order_detail.id)
      ensure_servable!(detail)
      ensure_order_not_locked!(detail)

      detail.update!(status: "served")

      transition_order_to_served!(detail.order)

      detail
    end
  end

  private

  def ensure_servable!(detail)
    return if SERVABLE_STATUSES.include?(detail.status)

    raise InvalidStatusError, "el detalle no puede servirse desde el estado #{detail.status}"
  end

  def ensure_order_not_locked!(detail)
    return unless detail.order.changes_locked?

    raise InvalidStatusError, "la orden no permite servir detalles"
  end

  def transition_order_to_served!(order)
    return unless %w[open in_preparation ready].include?(order.status)

    details = order.order_details.reload
    return unless details.any? { |detail| detail.status == "served" }
    return unless details.all? { |detail| NON_BLOCKING_STATUSES.include?(detail.status) }

    order.update!(status: "served")
  end
end