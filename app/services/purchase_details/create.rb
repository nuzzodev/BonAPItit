# app/services/purchase_details/create.rb
class PurchaseDetails::Create < ApplicationService
  class InvalidPurchaseError < StandardError; end

  def initialize(purchase:, measure:, quantity:, unit_cost_purchase:, ingredient: nil, dish: nil,
                 batch: nil, expiration_date: nil, line_subtotal: nil, created_by: nil,
                 internal: false)
    @purchase = purchase
    @ingredient = ingredient
    @dish = dish
    @measure = measure
    @quantity = quantity
    @unit_cost_purchase = unit_cost_purchase
    @batch = batch
    @expiration_date = expiration_date
    @line_subtotal = line_subtotal
    @created_by = created_by
    @internal = internal
  end

  def call
    # Solo Purchases::Create puede invocar este servicio. Cierra el gap
    # "no se pueden agregar detalles a una compra ya registrada".
    raise InvalidPurchaseError, "los detalles solo se crean dentro de Purchases::Create" unless @internal

    ActiveRecord::Base.transaction do
      raise InvalidPurchaseError, "no se pueden agregar detalles a una compra anulada" if @purchase.discarded?
      raise InvalidPurchaseError, "debe indicar un ingrediente o un platillo de reventa, pero no ambos" unless one_item?

      lock_item!

      factor = conversion_factor
      raise InvalidPurchaseError, "la medida debe tener un factor base mayor a cero" unless factor.positive?

      base_quantity = (@quantity.to_d * factor).round(6)
      unit_cost_base = (@unit_cost_purchase.to_d / factor).round(6)
      line_subtotal = @line_subtotal || (@quantity.to_d * @unit_cost_purchase.to_d).round(2)

      detail = @purchase.purchase_details.create!(
        **item_attributes,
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

  def one_item?
    @ingredient.present? ^ @dish.present?
  end

  # Cantidad de la medida de compra expresada en la medida base del
  # ingrediente (unidad en la que se lleva el stock). Para platillos de
  # reventa el stock siempre se lleva en unidades, así que solo aplica el
  # factor de la medida.
  def conversion_factor
    measure_factor = @measure.factor_base.to_d
    base_factor = @ingredient&.base_measure&.factor_base&.to_d || 1.to_d
    return 0.to_d unless base_factor.positive?

    measure_factor / base_factor
  end

  def item_attributes
    @ingredient.present? ? { ingredient: @ingredient } : { dish: @dish }
  end

  def lock_item!
    if @ingredient.present?
      @ingredient.lock!
      return
    end

    @dish.lock!
    raise InvalidPurchaseError, "el platillo debe ser de reventa" unless @dish.type == "resale"
    raise InvalidPurchaseError, "la medida debe ser de tipo unidad para un platillo de reventa" unless @measure.type == "unit"
  end

  def apply_stock(detail)
    if detail.ingredient.present?
      apply_ingredient_entry(detail)
    else
      apply_dish_entry(detail)
    end
  end

  def apply_ingredient_entry(detail)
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

  def apply_dish_entry(detail)
    dish = detail.dish
    dish.update!(stock: dish.stock.to_d + detail.base_quantity.to_d)

    StockMovement.create!(
      dish: dish,
      type: "resale_entry",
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
