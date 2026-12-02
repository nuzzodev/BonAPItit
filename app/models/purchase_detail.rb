# app/models/purchase_detail.rb
class PurchaseDetail < ApplicationRecord
  belongs_to :purchase, inverse_of: :purchase_details
  belongs_to :ingredient, optional: true, inverse_of: :purchase_details
  belongs_to :dish, optional: true, inverse_of: :purchase_details
  belongs_to :measure, inverse_of: :purchase_details

  after_create :create_ingredient_price_history
  before_destroy :prevent_destroy, prepend: true

  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_purchase, :unit_cost_base,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :purchase_must_be_kept, on: :create
  validate :exactly_one_item, on: :create
  validate :dish_must_be_resale, on: :create
  validate :measure_must_match_ingredient_base_measure_type, on: :create
  validate :measure_must_be_unit_for_dish, on: :create
  validate :base_quantity_must_match_measure, on: :create
  validate :unit_cost_base_must_match_measure, on: :create
  validate :cannot_be_modified, on: :update

  private

  def create_ingredient_price_history
    return if ingredient.nil?

    current_price = ingredient.current_base_price
    return if current_price.present? && current_price.to_d == unit_cost_base.to_d

    IngredientPriceHistory.create!(
      ingredient: ingredient,
      base_price: unit_cost_base,
      effective_date: purchase.date,
      origin: "purchase",
      reference_id: id
    )
  end

  def purchase_must_be_kept
    errors.add(:purchase, "está anulada") if purchase&.discarded?
  end

  def exactly_one_item
    return if ingredient.present? ^ dish.present?

    errors.add(:base, "debe indicar un ingrediente o un platillo de reventa, pero no ambos")
  end

  def dish_must_be_resale
    return if dish.nil? || dish.type == "resale"

    errors.add(:dish, "debe ser un platillo de reventa")
  end

  def measure_must_match_ingredient_base_measure_type
    return if ingredient.nil? || measure.nil? || ingredient.base_measure.nil?
    return if measure.type == ingredient.base_measure.type

    errors.add(:measure, "debe ser del mismo tipo que la medida base del ingrediente")
  end

  def measure_must_be_unit_for_dish
    return if dish.nil? || measure.nil?
    return if measure.type == "unit"

    errors.add(:measure, "debe ser de tipo unidad para platillos de reventa")
  end

  def base_quantity_must_match_measure
    return if measure.nil? || quantity.nil? || base_quantity.nil?

    factor = conversion_factor
    return unless factor.positive?

    expected = (quantity.to_d * factor).round(6)
    return if base_quantity.to_d.round(6) == expected

    errors.add(:base_quantity, "debe ser igual a la cantidad por el factor de la medida")
  end

  def unit_cost_base_must_match_measure
    return if measure.nil? || unit_cost_purchase.nil? || unit_cost_base.nil?

    factor = conversion_factor
    return unless factor.positive?

    expected = (unit_cost_purchase.to_d / factor).round(6)
    return if unit_cost_base.to_d.round(6) == expected

    errors.add(:unit_cost_base, "debe ser igual al costo unitario de compra dividido por el factor")
  end

  # Convierte la medida de compra a la medida base del ingrediente. Para
  # platillos de reventa el stock se lleva en unidades.
  def conversion_factor
    measure_factor = measure.factor_base.to_d
    base_factor = ingredient&.base_measure&.factor_base&.to_d || 1.to_d
    return 0.to_d unless base_factor.positive?

    measure_factor / base_factor
  end

  def cannot_be_modified
    errors.add(:base, "los detalles de compra no se pueden editar; anule la compra y regístrela nuevamente")
  end

  def prevent_destroy
    errors.add(:base, "los detalles de compra no se pueden eliminar; anule la compra")
    throw :abort
  end
end
