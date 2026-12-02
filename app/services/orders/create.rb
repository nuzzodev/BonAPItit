# app/services/orders/create.rb
class Orders::Create < ApplicationService
  class InvalidOrderError < StandardError; end

  def initialize(user:, order_params:, details_params:)
    @user = user
    @order_params = order_params
    @details_params = details_params
  end

  def call
    ActiveRecord::Base.transaction do
      raise InvalidOrderError, "Debe agregar al menos un platillo o combo." if @details_params.blank?

      order = Order.create!(
        user: @user,
        customer_id: @order_params[:customer_id],
        notes: @order_params[:notes],
        opened_at: Time.current,
        order_details_attributes: @details_params
      )

      order.reload
    end
  end
end
