class Orders::Cancel < ApplicationService
  class InvalidStatusError < StandardError; end

  CANCELLABLE_STATUSES = %w[open].freeze

  def initialize(order:, created_by: nil)
    @order = order
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      ensure_cancellable!(order)
      ensure_no_prepared_details!(order)

      cancel_pending_details!(order)

      order.update!(status: "cancelled", closed_at: Time.current)

      order
    end
  end

  private

  def ensure_cancellable!(order)
    return if CANCELLABLE_STATUSES.include?(order.status)

    raise InvalidStatusError, "solo se puede cancelar una orden abierta (estado actual: #{order.status})"
  end

  def ensure_no_prepared_details!(order)
    prepared = order.order_details.where(status: %w[in_preparation ready served]).exists?
    return unless prepared

    raise InvalidStatusError, "no se puede cancelar: hay detalles ya preparados o servidos"
  end

  def cancel_pending_details!(order)
    order.order_details.where(status: "pending").update_all(status: "cancelled", updated_at: Time.current)
    order.recalculate_totals!
  end
end