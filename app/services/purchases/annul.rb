# app/services/purchases/annul.rb
class Purchases::Annul < ApplicationService
  class NotAnnullableError < StandardError; end

  ENTRY_TYPES = %w[purchase resale_entry].freeze
  INGREDIENT_OUTGOING_TYPES = %w[sale_consumption waste adjustment_negative].freeze
  DISH_OUTGOING_TYPES = %w[resale_exit waste adjustment_negative].freeze

  def initialize(purchase:, created_by: nil)
    @purchase = purchase
    @created_by = created_by
  end

  def call
    ActiveRecord::Base.transaction do
      @purchase.lock!

      raise NotAnnullableError, "la compra ya está anulada" if @purchase.discarded?
      raise NotAnnullableError, "solo se puede anular una compra dentro del día siguiente a su carga" unless @purchase.annullable?

      details = @purchase.purchase_details.includes(:ingredient, :dish, :measure).to_a
      lock_items(details)
      details.each { |detail| validate_annullable_detail!(detail) }
      details.each { |detail| reverse_stock(detail) }

      @purchase.discard!
      @purchase
    end
  end

  private

  def lock_items(details)
    @locked_ingredients = Ingredient.where(id: details.filter_map(&:ingredient_id))
                                    .order(:id)
                                    .lock
                                    .index_by(&:id)
    @locked_dishes = Dish.where(id: details.filter_map(&:dish_id))
                         .order(:id)
                         .lock
                         .index_by(&:id)
  end

  def validate_annullable_detail!(detail)
    movement = original_movement(detail)
    return unless movement

    if stock_consumed_after?(detail, movement)
      raise NotAnnullableError, "no se puede anular: el stock de #{item_name(detail)} ya fue consumido"
    end

    item = locked_item(detail)
    return if item.stock.to_d >= detail.base_quantity.to_d

    raise NotAnnullableError, "no se puede anular: stock insuficiente de #{item.name}"
  end

  def reverse_stock(detail)
    return unless original_movement(detail)

    item = locked_item(detail)
    item.update!(stock: item.stock.to_d - detail.base_quantity.to_d)

    attributes = {
      type: entry_type(detail),
      quantity: -detail.quantity,
      measure: detail.measure,
      base_quantity: -detail.base_quantity,
      unit_cost_base: detail.unit_cost_base,
      value: (detail.base_quantity.to_d * detail.unit_cost_base.to_d).round(2),
      reference: detail,
      date: Time.current,
      created_by: @created_by,
      notes: "Anulación de compra #{@purchase.invoice_number}".strip
    }
    attributes[detail.ingredient_id.present? ? :ingredient : :dish] = item

    StockMovement.create!(attributes)
  end

  def original_movement(detail)
    StockMovement.where(reference: detail, type: entry_type(detail))
                 .where("base_quantity > 0")
                 .order(:created_at)
                 .first
  end

  def stock_consumed_after?(detail, movement)
    scope = StockMovement.where("created_at >= ?", movement.created_at)

    if detail.ingredient_id.present?
      scope.where(ingredient_id: detail.ingredient_id, type: INGREDIENT_OUTGOING_TYPES).exists?
    else
      scope.where(dish_id: detail.dish_id, type: DISH_OUTGOING_TYPES).exists?
    end
  end

  def entry_type(detail)
    detail.ingredient_id.present? ? "purchase" : "resale_entry"
  end

  def locked_item(detail)
    if detail.ingredient_id.present?
      @locked_ingredients.fetch(detail.ingredient_id)
    else
      @locked_dishes.fetch(detail.dish_id)
    end
  end

  def item_name(detail)
    detail.ingredient_id.present? ? detail.ingredient.name : detail.dish.name
  end
end
