# app/models/waste.rb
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

  before_update :prevent_changes_on_approved
  before_discard :reverse_waste_stock
  before_undiscard :prevent_undiscard_on_approved

  validates :date, presence: true
  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_base, presence: true, numericality: true
  validates :value, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :type, presence: true, length: { maximum: 30 }, inclusion: { in: TYPES }
  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validate :exactly_one_item
  validate :dish_must_be_resale
  validate :measure_must_be_unit_for_dish

  def pending?
    status == "pending"
  end

  def approved?
    status == "approved"
  end

  def rejected?
    status == "rejected"
  end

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

  def prevent_changes_on_approved
    return unless approved_in_database?

    allowed = %w[discarded_at]
    return if (changed - allowed).empty?

    errors.add(:base, "una merma aprobada no puede modificarse")
    throw :abort
  end

  def approved_in_database?
    attribute_in_database(:status) == "approved"
  end

  def prevent_undiscard_on_approved
    return unless approved?

    errors.add(:base, "no se puede restaurar una merma aprobada; revierte el stock primero")
    throw :abort
  end

  def reverse_waste_stock
    return unless approved?

    original = StockMovement.where(reference: self, type: "waste").order(created_at: :asc).first
    return if original.nil?

    ActiveRecord::Base.transaction do
      item = original.ingredient || original.dish
      return unless item

      reverse_base_quantity = -original.base_quantity.to_d
      reverse_quantity = -original.quantity.to_d

      if item.is_a?(Ingredient)
        item = Ingredient.lock.find(item.id)
      elsif item.is_a?(Dish)
        item = Dish.lock.find(item.id)
      end

      item.update!(stock: item.stock.to_d + reverse_base_quantity)

      StockMovement.create!(
        original.ingredient_id.present? ? { ingredient: item } : { dish: item },
        type: "adjustment_positive",
        quantity: reverse_quantity,
        measure: original.measure,
        base_quantity: reverse_base_quantity,
        unit_cost_base: original.unit_cost_base,
        value: original.value,
        reference: self,
        date: Time.current,
        created_by: Current.user,
        notes: "Reversión de merma #{id}".strip
      )
    end
  end
end
