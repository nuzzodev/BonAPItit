# app/services/orders/pay.rb
class Orders::Pay < ApplicationService
  class InvalidPaymentError < StandardError; end
  class InvalidStatusError < StandardError; end

  def initialize(order:, details:, date: Time.current, created_by: nil)
    @order = order
    @details = details
    @date = date
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      ensure_payable!(order)
      ensure_no_previous_payment!(order)
      ensure_all_details_served!(order)

      # El pago es el comprobante de una orden ya cerrada: no recalcula
      # subtotal, IVA, propina ni total. Solo valida y registra el desglose.
      details = normalize_details(@details)
      validate_details_total!(details, order)

      payment = create_payment!(order, details)

      order.pay!

      payment
    end
  end

  private

  def ensure_payable!(order)
    return if order.may_pay?

    raise InvalidStatusError, "la orden no está lista para pago (estado actual: #{order.status})"
  end

  def ensure_no_previous_payment!(order)
    return unless order.payments.exists?

    raise InvalidPaymentError, "la orden ya tiene un pago registrado"
  end

  def ensure_all_details_served!(order)
    details = order.order_details.reload
    return if details.any? && details.all? { |detail| detail.served? || detail.cancelled? }

    raise InvalidStatusError, "la orden tiene platillos pendientes de servir"
  end

  def normalize_details(details)
    details.map do |detail|
      attrs = detail.to_h.symbolize_keys
      {
        payment_type_id: attrs[:payment_type_id] || attrs.dig(:payment_type, :id),
        amount: attrs[:amount].to_d,
        reference: attrs[:reference]
      }
    end
  end

  def validate_details_total!(details, order)
    details_total = details.sum { |detail| detail[:amount] }.round(2)
    expected_total = order.total.to_d.round(2)
    return if details_total == expected_total

    diff = (details_total - expected_total).abs
    direction = details_total < expected_total ? "faltan" : "sobran"

    raise InvalidPaymentError,
      "#{direction.capitalize} $ #{format('%.2f', diff)} " \
      "para completar el total de $ #{format('%.2f', expected_total)}"
  end

  def create_payment!(order, details)
    payment = order.payments.new(total: order.total, date: @date, created_by: @created_by)

    details.each do |detail|
      payment.payment_details.build(
        payment_type_id: detail[:payment_type_id],
        amount: detail[:amount],
        reference: detail[:reference]
      )
    end

    payment.save!
    payment
  end
end
