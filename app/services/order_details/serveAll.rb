class OrderDetails::ServeAll < ApplicationService
  class InvalidStatusError < StandardError; end
  class NoServableDetailsError < StandardError; end

  SERVABLE_STATUSES = %w[in_preparation ready].freeze
  NON_BLOCKING_STATUSES = %w[served cancelled].freeze

  def initialize(order:, created_by: nil)
    @order = order
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      ensure_order_not_locked!(order)

      details = lock_servable_details!(order)
      raise NoServableDetailsError, "la orden no tiene detalles servibles" if details.empty?

      ids = details.map(&:id)
      OrderDetail.where(id: ids).update_all(status: "served", updated_at: Time.current)

      transition_order_to_served!(order)

      order
    end
  end

  private

  def ensure_order_not_locked!(order)
    return unless order.changes_locked?

    raise InvalidStatusError, "la orden no permite servir detalles"
  end

  def lock_servable_details!(order)
    order.order_details
         .where(status: SERVABLE_STATUSES)
         .order(:id)
         .lock
         .to_a
  end

  def transition_order_to_served!(order)
    return unless %w[open in_preparation ready].include?(order.status)

    details = order.order_details.reload
    return unless details.any? { |detail| detail.status == "served" }
    return unless details.all? { |detail| NON_BLOCKING_STATUSES.include?(detail.status) }

    order.update!(status: "served")
  end
end