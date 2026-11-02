class PurchaseDetails::Create < ApplicationService
  class InvalidPurchaseError < StandardError; end

  def initialize(purchase:, ingredient:, measure:, quantity:, unit_cost_purchase:,
                 batch: nil, expiration_date: nil, line_subtotal: nil, created_by: nil)
    @purchase = purchase
    @ingredient = ingredient
    @measure = measure
    @quantity = quantity
    @unit_cost_purchase = unit_cost_purchase
    @batch = batch
    @expiration_date = expiration_date
    @line_subtotal = line_subtotal
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      raise InvalidPurchaseError, "no se pueden agregar detalles a una compra anulada" if @purchase.discarded?

      @ingredient.lock!

      factor = @measure.factor_base.to_d
      raise InvalidPurchaseError, "la medida debe tener un factor base mayor a cero" unless factor.positive?

      base_quantity = (@quantity.to_d * factor).round(6)
      unit_cost_base = (@unit_cost_purchase.to_d / factor).round(6)
      line_subtotal = @line_subtotal || (@quantity.to_d * @unit_cost_purchase.to_d).round(2)

      detail = @purchase.purchase_details.create!(
        ingredient: @ingredient,
        measure: @measure,
        quantity: @quantity.to_d,
        base_quantity: base_quantity,
        unit_cost_purchase: @unit_cost_purchase.to_d,
        unit_cost_base: unit_cost_base,
        line_subtotal: line_subtotal,
        batch: @batch,
        expiration_date: @expiration_date
      )

      apply_stock(detail)
      detail
    end
  end

  private

  def apply_stock(detail)
    ingredient = detail.ingredient
    ingredient.update!(stock: ingredient.stock.to_d + detail.base_quantity.to_d)

    StockMovement.create!(
      ingredient: ingredient,
      type: "purchase",
      quantity: detail.quantity,
      measure: detail.measure,
      base_quantity: detail.base_quantity,
      unit_cost_base: detail.unit_cost_base,
      value: (detail.base_quantity.to_d * detail.unit_cost_base.to_d).round(2),
      reference: detail,
      date: @purchase.date,
      created_by: @created_by,
      notes: "Compra #{@purchase.invoice_number}".strip
    )
  end
end
