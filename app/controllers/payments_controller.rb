class PaymentsController < ApplicationController
  load_and_authorize_resource :order
  load_and_authorize_resource :payment, through: :order

  def new
    # Recalcular totales si el tax no está calculado (órdenes creadas antes del fix).
    # Usar update_columns para no validar @payment (que CanCan construyó antes).
    if @order.subtotal.to_d > 0 && @order.tax.to_d.zero? && @order.tax_rate.positive?
      subtotal = @order.order_details
                      .reject(&:marked_for_destruction?)
                      .reject { |d| d.status == "cancelled" }
                      .sum { |d| d.subtotal.to_d }
      tax = (subtotal * @order.tax_rate).round(2)
      total = subtotal + tax + @order.tip.to_d
      @order.update_columns(subtotal: subtotal, tax: tax, total: total)
      @order.reload
    end

    @payment = @order.payments.build
    @payment.payment_details.build
    @payment_types = PaymentType.kept.order(:name)
  end

  def create
    authorize! :create, Payment

    OrderDetails::ServeAll.call(order: @order, created_by: current_user) if servable_details_exist?

    details = normalize_details(payment_params[:payment_details_attributes])
    tip = tip_param

    validate_details!(details, tip)

    Orders::Pay.call(
      order: @order,
      details: details,
      tip: tip,
      created_by: current_user
    )

    redirect_to order_path(@order), notice: "Pago registrado. Orden pagada."
  rescue Orders::Pay::InvalidStatusError,
         Orders::Pay::InvalidPaymentError,
         PaymentsController::InvalidPaymentError => e
    @payment = @order.payments.build
    @payment.payment_details.build
    @payment_types = PaymentType.kept.order(:name)
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end

  private

  class InvalidPaymentError < StandardError; end

  def payment_params
    params.require(:payment).permit(
      payment_details_attributes: %i[payment_type_id amount reference]
    )
  end

  def tip_param
    (params.dig(:payment, :tip).presence || 0).to_d
  end

  def normalize_details(attributes_hash)
    return [] if attributes_hash.blank?

    attributes_hash.values
      .reject { |d| d[:payment_type_id].blank? && d[:amount].blank? }
      .map do |d|
        {
          payment_type_id: d[:payment_type_id].presence,
          amount: d[:amount].to_d,
          reference: d[:reference].presence
        }
      end
  end

  def validate_details!(details, tip)
    if details.blank?
      raise InvalidPaymentError, "Debe indicar al menos un método de pago."
    end

    if details.any? { |d| d[:amount].to_d <= 0 }
      raise InvalidPaymentError, "Cada monto debe ser mayor a cero."
    end

    if details.any? { |d| d[:payment_type_id].blank? }
      raise InvalidPaymentError, "Cada pago debe tener un método seleccionado."
    end

    type_ids = details.map { |d| d[:payment_type_id] }
    if type_ids.size != type_ids.uniq.size
      raise InvalidPaymentError, "No se permite repetir el mismo método de pago."
    end

    expected_total = (@order.subtotal.to_d + @order.tax.to_d + tip).round(2)
    details_total = details.sum { |d| d[:amount].to_d }.round(2)

    if details_total != expected_total
      diff = (details_total - expected_total).abs
      if details_total < expected_total
        raise InvalidPaymentError,
          "Faltan #{format('%.2f', diff)} Bs. para completar el total de #{format('%.2f', expected_total)} Bs."
      else
        raise InvalidPaymentError,
          "El monto excede el total por #{format('%.2f', diff)} Bs. Ajusta los montos."
      end
    end
  end

  def servable_details_exist?
    @order.order_details.where(status: %w[in_preparation ready]).exists?
  end
end