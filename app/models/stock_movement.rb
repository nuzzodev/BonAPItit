# app/models/stock_movement.rb
class StockMovement < ApplicationRecord
  include ImmutableLedger

  self.inheritance_column = nil

  TYPES = %w[
    purchase
    sale_consumption
    waste
    adjustment_positive
    adjustment_negative
    resale_entry
    resale_exit
  ].freeze

  INGREDIENT_TYPES = %w[
    purchase
    sale_consumption
    waste
    adjustment_positive
    adjustment_negative
  ].freeze

  DISH_TYPES = %w[
    resale_entry
    resale_exit
    waste
    adjustment_positive
    adjustment_negative
  ].freeze

  belongs_to :ingredient, optional: true, inverse_of: :stock_movements
  belongs_to :dish, optional: true, inverse_of: :stock_movements
  belongs_to :measure, inverse_of: :stock_movements
  belongs_to :created_by, class_name: "User", optional: true, inverse_of: :stock_movements
  belongs_to :reference, polymorphic: true, optional: true

  validates :quantity, :base_quantity, presence: true, numericality: true
  validates :date, presence: true
  validates :type, presence: true, length: { maximum: 40 }, inclusion: { in: TYPES }
  validates :reference_type, length: { maximum: 50 }, allow_nil: true
  validate :exactly_one_item
  validate :dish_must_be_resale
  validate :type_must_match_item
  validate :measure_must_be_unit_for_dish

  private

  def exactly_one_item
    return if ingredient.present? ^ dish.present?

    errors.add(:base, "debe indicar un ingrediente o un platillo de reventa, pero no ambos")
  end

  def dish_must_be_resale
    return if dish.nil? || dish.type == "resale"

    errors.add(:dish, "debe ser un platillo de reventa")
  end

  def type_must_match_item
    return if type.blank?

    allowed_types = ingredient.present? ? INGREDIENT_TYPES : DISH_TYPES
    return if allowed_types.include?(type)

    item = ingredient.present? ? "ingrediente" : "platillo de reventa"
    errors.add(:type, "no es válido para un #{item}")
  end

  def measure_must_be_unit_for_dish
    return if dish.nil? || measure.nil?
    return if measure.type == "unit"

    errors.add(:measure, "debe ser de tipo unidad para platillos de reventa")
  end
end
