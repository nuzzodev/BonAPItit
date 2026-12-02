# app/services/order_details/serve_all.rb
class OrderDetails::ServeAll < ApplicationService
  class InvalidStatusError < StandardError; end
  class NoServableDetailsError < StandardError; end

  SERVABLE_STATUSES = %w[in_preparation ready].freeze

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

      details.each(&:serve!)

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
    order.serve! if order.may_serve?
  end
end
