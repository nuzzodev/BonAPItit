class Orders::Pay < ApplicationService
  class InvalidPaymentError < StandardError; end
  class InvalidStatusError < StandardError; end

  PAYABLE_STATUSES = %w[served].freeze

  def initialize(order:, details:, tip: 0, date: Time.current, created_by: nil)
    @order = order
    @details = details
    @tip = tip.to_d
    @date = date
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      order = Order.lock.find(@order.id)
      ensure_payable!(order)
      ensure_no_previous_payment!(order)

      apply_tax!(order)
      apply_tip!(order)
      recalculate_total!(order)

      details = normalize_details(@details)
      validate_details_total!(details, order)

      payment = create_payment!(order, details)

      mark_order_as_paid!(order)

      payment
    end
  end

  private

  def ensure_payable!(order)
    return if PAYABLE_STATUSES.include?(order.status)

    raise InvalidStatusError, "la orden no está lista para pago (estado actual: #{order.status})"
  end

  def ensure_no_previous_payment!(order)
    return unless order.payments.exists?

    raise InvalidPaymentError, "la orden ya tiene un pago registrado"
  end

  def apply_tax!(order)
    # Re-calcula con la tasa vigente. Si la tasa no cambió desde la creación,
    # el resultado es el mismo. Si cambió, el tax final es el de la tasa actual.
    order.tax = (order.subtotal.to_d * order.tax_rate).round(2)
  end

  def apply_tip!(order)
    order.tip = @tip
  end

  def recalculate_total!(order)
    order.total = order.subtotal.to_d + order.tax.to_d + order.tip.to_d
    order.save!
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
    details_total = details.sum { |detail| detail[:amount] }
    return if details_total == order.total.to_d

    diff = (details_total - order.total.to_d).abs
    direction = details_total < order.total.to_d ? "faltan" : "sobran"

    raise InvalidPaymentError,
      "#{direction.capitalize} #{format('%.2f', diff)} Bs. " \
      "para completar el total de #{format('%.2f', order.total.to_d)} Bs."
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

  def mark_order_as_paid!(order)
    order.update!(status: "paid", closed_at: Time.current)
  end
end