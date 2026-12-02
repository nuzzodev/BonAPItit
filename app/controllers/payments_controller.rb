# app/controllers/payments_controller.rb
class PaymentsController < ApplicationController
  load_and_authorize_resource :order
  load_and_authorize_resource :payment, through: :order

  def new
    @payment = @order.payments.build
    @payment.payment_details.build
    @payment_types = PaymentType.kept.order(:name)
  end

  def create
    authorize! :create, Payment

    details = normalize_details(payment_params[:payment_details_attributes])

    validate_details!(details)

    Orders::Pay.call(
      order: @order,
      details: details,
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

  def validate_details!(details)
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

    # La validación del total vive en Orders::Pay: una sola fuente de verdad.
  end
end
