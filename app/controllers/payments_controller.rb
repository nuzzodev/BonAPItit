class PaymentsController < ApplicationController
  load_and_authorize_resource :order
  load_and_authorize_resource :payment, through: :order

  def new
    @payment = @order.payments.build
    @payment_types = PaymentType.kept.order(:name)
  end

  def create
    authorize! :create, Payment

    OrderDetails::ServeAll.call(order: @order, created_by: current_user) if servable_details_exist?

    # Fase 8: usar strong params en vez de params.dig directo (evita
    # ForbiddenAttributesError al pasar Parameters a Orders::Pay).
    payment_attrs = payment_params

    details = payment_attrs[:payment_details_attributes].values.map do |d|
      {
        payment_type_id: d[:payment_type_id],
        amount: d[:amount].to_d,
        reference: d[:reference].presence
      }
    end

    raise Orders::Pay::InvalidPaymentError, "Debe indicar al menos un detalle de pago" if details.blank? || details.all? { |d| d[:amount].zero? }

    Orders::Pay.call(
      order: @order,
      details: details,
      tip: payment_attrs[:tip].presence || 0,
      created_by: current_user
    )

    redirect_to order_path(@order), notice: "Pago registrado. Orden pagada."
  rescue Orders::Pay::InvalidStatusError, Orders::Pay::InvalidPaymentError => e
    @payment = @order.payments.build
    @payment_types = PaymentType.kept.order(:name)
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_entity
  end

  private

  def payment_params
    params.require(:payment).permit(
      :tip,
      payment_details_attributes: %i[payment_type_id amount reference]
    )
  end

  def servable_details_exist?
    @order.order_details.where(status: %w[in_preparation ready]).exists?
  end
end