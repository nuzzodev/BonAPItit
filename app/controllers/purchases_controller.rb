# app/controllers/purchases_controller.rb
class PurchasesController < ApplicationController
  class EmptyDetailsError < StandardError; end

  load_and_authorize_resource except: [ :create ]

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Purchase.with_discarded : Purchase.kept
    scope = scope.includes(:supplier, :payment_type).order(date: :desc, created_at: :desc)

    if params[:supplier_id].present?
      scope = scope.where(supplier_id: params[:supplier_id])
    end

    if params[:from].present?
      scope = scope.where("date >= ?", Date.parse(params[:from]))
    end

    if params[:to].present?
      scope = scope.where("date <= ?", Date.parse(params[:to]))
    end

    @pagy, @purchases = pagy(scope)
    @suppliers = Supplier.kept.order(:name)
  end

  def show; end

  def new
    @purchase = Purchase.new(date: Date.current)
    @purchase.purchase_details.build
    @new_supplier = Supplier.new
    load_form_collections
  end

  def create
    authorize! :create, Purchase

    details = build_details_from_params

    purchase = Purchases::Create.call(
      supplier: Supplier.kept.find(params.dig(:purchase, :supplier_id)),
      date: parse_purchase_date,
      details: details,
      invoice_number: params.dig(:purchase, :invoice_number),
      payment_type: PaymentType.kept.find(params.dig(:purchase, :payment_type_id)),
      tax: params.dig(:purchase, :tax).presence || 0,
      notes: params.dig(:purchase, :notes),
      created_by: current_user
    )

    redirect_to purchase_path(purchase), notice: "Compra registrada correctamente."
  rescue EmptyDetailsError => e
    render_purchase_form_error(e.message)
  rescue ActiveRecord::RecordInvalid => e
    render_purchase_form_error(e.record.errors.full_messages.to_sentence)
  rescue PurchaseDetails::Create::InvalidPurchaseError => e
    render_purchase_form_error(e.message)
  rescue ActiveRecord::RecordNotFound
    render_purchase_form_error("No se encontró el proveedor o el método de pago.")
  rescue Date::Error
    render_purchase_form_error("La fecha de la compra no es válida.")
  end

  def annul
    Purchases::Annul.call(purchase: @purchase, created_by: current_user)
    redirect_to purchase_path(@purchase), notice: "Compra anulada. Stock revertido."
  rescue Purchases::Annul::NotAnnullableError => e
    redirect_to purchase_path(@purchase), alert: e.message
  end

  private

  def parse_purchase_date
    Date.parse(params.dig(:purchase, :date).to_s)
  end

  def render_purchase_form_error(message)
    @purchase = Purchase.new(purchase_params_for_display)
    @purchase.purchase_details.build
    @new_supplier = Supplier.new
    load_form_collections
    flash.now[:alert] = "Error al registrar compra: #{message}"
    render :new, status: :unprocessable_entity
  end

  def load_form_collections
    @ingredients = Ingredient.kept.includes(:base_measure).order(:name)
    @dishes = Dish.kept.where(type: "resale").order(:name)
    @measures = Measure.order(:type, :name)
    @suppliers = Supplier.kept.order(:name)
    @payment_types = PaymentType.kept.order(:name)
    @default_tax = (Setting.tax_rate * 100).round(2)
  end

  def purchase_params
    params.require(:purchase).permit(
      :supplier_id, :date, :invoice_number, :payment_type_id, :tax, :notes,
      purchase_details_attributes: %i[
        ingredient_id dish_id measure_id quantity unit_cost_purchase
        batch expiration_date _destroy
      ]
    )
  end

  def purchase_params_for_display
    params.require(:purchase).permit(:supplier_id, :date, :invoice_number, :payment_type_id, :tax, :notes)
  end

  def build_details_from_params
    raw = params.dig(:purchase, :purchase_details_attributes) || {}
    details = []

    raw.each_value do |attrs|
      next if attrs[:_destroy] == "1"

      ingredient = attrs[:ingredient_id].present? ? Ingredient.find(attrs[:ingredient_id]) : nil
      dish = attrs[:dish_id].present? ? Dish.find(attrs[:dish_id]) : nil
      next if ingredient.nil? && dish.nil?
      next if attrs[:measure_id].blank? || attrs[:quantity].blank? || attrs[:unit_cost_purchase].blank?

      measure = Measure.find(attrs[:measure_id])
      quantity = attrs[:quantity].to_d
      unit_cost = attrs[:unit_cost_purchase].to_d
      next if quantity.zero?

      details << {
        ingredient: ingredient,
        dish: dish,
        measure: measure,
        quantity: quantity,
        unit_cost_purchase: unit_cost,
        batch: attrs[:batch],
        expiration_date: attrs[:expiration_date]
      }
    end

    raise EmptyDetailsError, "Debe agregar al menos un detalle a la compra" if details.empty?
    details
  end
end
