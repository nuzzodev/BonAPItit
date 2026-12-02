# test/integration/measure_type_consistency_test.rb
class Waste < ApplicationRecord
  include Discard::Model

  self.inheritance_column = nil

  TYPES = %w[production expiration shortage adjustment].freeze
  STATUSES = %w[pending approved rejected].freeze

  belongs_to :ingredient, optional: true, inverse_of: :wastes
  belongs_to :dish, optional: true, inverse_of: :wastes
  belongs_to :measure, inverse_of: :wastes
  belongs_to :reported_by, class_name: "User", optional: true, inverse_of: :reported_wastes
  belongs_to :approved_by, class_name: "User", optional: true, inverse_of: :approved_wastes

  validates :date, presence: true
  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_base, presence: true, numericality: true
  validates :value, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :type, presence: true, length: { maximum: 30 }, inclusion: { in: TYPES }
  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validate :exactly_one_item
  validate :dish_must_be_resale
  validate :measure_must_be_unit_for_dish
  validate :measure_must_match_ingredient_base_measure_type

  private

  def exactly_one_item
    return if ingredient.present? ^ dish.present?

    errors.add(:base, "debe indicar un ingrediente o un platillo de reventa, pero no ambos")
  end

  def dish_must_be_resale
    return if dish.nil? || dish.type == "resale"

    errors.add(:dish, "debe ser un platillo de reventa")
  end

  def measure_must_be_unit_for_dish
    return if dish.nil? || measure.nil?
    return if measure.type == "unit"

    errors.add(:measure, "debe ser de tipo unidad para platillos de reventa")
  end

  # §19: measure type matches ingredient base_measure type.
  # Aunque Wastes::Create ya lo valida, el modelo también lo enforce
  # para consistencia con StockMovement y defensa en profundidad.
  def measure_must_match_ingredient_base_measure_type
    return if ingredient.nil? || measure.nil? || ingredient.base_measure.nil?
    return if measure.type == ingredient.base_measure.type

    errors.add(:measure, "debe ser del mismo tipo que la medida base del ingrediente")
  end
end