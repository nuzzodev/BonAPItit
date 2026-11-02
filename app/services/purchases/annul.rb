class Purchases::Annul < ApplicationService
  class NotAnnullableError < StandardError; end

  OUTGOING_TYPES = %w[sale_consumption waste adjustment_negative].freeze

  def initialize(purchase:, created_by: nil)
    @purchase = purchase
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      @purchase.lock!

      raise NotAnnullableError, "la compra ya está anulada" if @purchase.discarded?
      raise NotAnnullableError, "solo se puede anular una compra dentro del día siguiente a su carga" unless @purchase.annullable?

      details = @purchase.purchase_details.includes(:ingredient, :measure).to_a
      lock_ingredients(details)
      details.each { |detail| validate_annullable_detail!(detail) }
      details.each { |detail| reverse_stock(detail) }

      @purchase.discard!
      @purchase
    end
  end

  private

  def lock_ingredients(details)
    ingredient_ids = details.map(&:ingredient_id).uniq.sort

    @locked_ingredients = Ingredient.where(id: ingredient_ids).order(:id).lock.index_by(&:id)
  end

  def validate_annullable_detail!(detail)
    movement = original_movement(detail)
    return unless movement

    if stock_consumed_after?(detail, movement)
      raise NotAnnullableError, "no se puede anular: el stock de #{detail.ingredient.name} ya fue consumido"
    end

    ingredient = @locked_ingredients.fetch(detail.ingredient_id)
    return if ingredient.stock.to_d >= detail.base_quantity.to_d

    raise NotAnnullableError, "no se puede anular: stock insuficiente de #{ingredient.name}"
  end

  def reverse_stock(detail)
    return unless original_movement(detail)

    ingredient = @locked_ingredients.fetch(detail.ingredient_id)
    ingredient.update!(stock: ingredient.stock.to_d - detail.base_quantity.to_d)

    StockMovement.create!(
      ingredient: ingredient,
      type: "purchase",
      quantity: -detail.quantity,
      measure: detail.measure,
      base_quantity: -detail.base_quantity,
      unit_cost_base: detail.unit_cost_base,
      value: (detail.base_quantity.to_d * detail.unit_cost_base.to_d).round(2),
      reference: detail,
      date: Time.current,
      created_by: @created_by,
      notes: "Anulación de compra #{@purchase.invoice_number}".strip
    )
  end

  def original_movement(detail)
    StockMovement.where(reference: detail, type: "purchase")
                 .where("base_quantity > 0")
                 .order(:created_at)
                 .first
  end

  def stock_consumed_after?(detail, movement)
    StockMovement.where(ingredient_id: detail.ingredient_id, type: OUTGOING_TYPES)
                 .where("created_at >= ?", movement.created_at)
                 .exists?
  end
end
