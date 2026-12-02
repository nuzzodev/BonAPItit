# app/services/order_details/create_batch.rb
class OrderDetails::CreateBatch < ApplicationService
  class InvalidOrderError < StandardError; end
  class InvalidDetailsError < StandardError; end

  def initialize(order:, details:, created_by:)
    @order = order
    @details = details
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      validate_order_state!
      validate_details!

      created = @details.map do |attrs|
        @order.order_details.create!(
          dish_id: attrs[:dish_id].presence,
          combo_id: attrs[:combo_id].presence,
          quantity: attrs[:quantity].presence || 1,
          notes: attrs[:notes].presence
        )
      end

      @order.reload
      created
    end
  rescue ActiveRecord::RecordInvalid => e
    raise InvalidDetailsError, e.record.errors.full_messages.join(", ")
  end

  private

  def validate_order_state!
    if @order.status.in?(Order::LOCKED_STATUSES)
      raise InvalidOrderError, "No se pueden agregar detalles a una orden pagada o cancelada."
    end
  end

  def validate_details!
    if @details.blank?
      raise InvalidOrderError, "Debe agregar al menos un platillo o combo."
    end
  end
end
