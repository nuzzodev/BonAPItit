class Payments::Create < ApplicationService
  class InvalidPaymentError < StandardError; end

  def initialize(order:, details:, date: Time.current, created_by: nil)
    @order = order
    @details = details
    @date = date
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      details = @details.map { |detail| detail.to_h.symbolize_keys }
      details_total = details.sum { |detail| detail[:amount].to_d }
      existing_total = order.payments.sum(:total).to_d

      unless existing_total + details_total == order.total.to_d
        raise InvalidPaymentError, "la suma de los detalles de pago debe ser igual al total de la orden"
      end

      payment = order.payments.new(total: details_total, date: @date, created_by: @created_by)
      details.each do |detail|
        payment.payment_details.build(
          detail.slice(:payment_type, :payment_type_id, :amount, :reference)
        )
      end

      payment.save!
      payment
    end
  end
end
