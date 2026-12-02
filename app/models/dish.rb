# app/models/dish.rb
class Dish < ApplicationRecord
  include Discard::Model
  include HasImages
  audited

  self.inheritance_column = nil

  TYPES = %w[recipe resale].freeze

  has_many :dish_combos, inverse_of: :dish
  has_many :combos, through: :dish_combos
  has_many :dish_ingredients, inverse_of: :dish
  has_many :ingredients, through: :dish_ingredients
  has_many :order_details, inverse_of: :dish
  has_many :sale_price_histories, inverse_of: :dish
  has_many :purchase_details, inverse_of: :dish
  has_many :stock_movements, inverse_of: :dish
  has_many :wastes, inverse_of: :dish

  # reject_if: :all_blank → ignora los DishIngredient vacíos del form
  # (ej. en resale, donde las filas del recipeWrapper están ocultas pero en el DOM).
  accepts_nested_attributes_for :dish_ingredients, allow_destroy: true,
                                reject_if: :all_blank
  accepts_nested_attributes_for :dish_combos, allow_destroy: true

  after_update_commit :recalculate_combos_total_cost, if: :cost_or_discard_changed?
  before_validation :calculate_cost_and_profitability

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :type, presence: true, length: { maximum: 20 }, inclusion: { in: TYPES }
  validates :sale_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :cost, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :stock_consistency_by_type
  validate :type_cannot_change, on: :update

  def recalculate_cost!
    return unless type == "recipe"

    calculate_cost
    calculate_profitability
    save!
  end

  def sold?
    order_details.where.not(status: "cancelled").exists? ||
      combos.joins(:order_details).where.not(order_details: { status: "cancelled" }).exists?
  end

  private

  def calculate_cost_and_profitability
    calculate_cost if type == "recipe"
    # En resale, el costo es editable, pero si viene vacío lo dejamos en 0
    # para que `presence: true` no falle.
    self.cost = 0.to_d if type == "resale" && cost.blank?
    calculate_profitability
  end

  def calculate_cost
    # WORKAROUND Rails 8.1.4: CollectionProxy#reject (y .to_a) lanza
    # NoMethodError has_query_constraints?. Consultamos directo con un
    # Relation (no CollectionProxy) para evitar la cadena rota.
    # Remover cuando se actualice Rails y el bug esté resuelto.
    items = DishIngredient.where(dish_id: id).to_a
    self.cost = items.reject(&:marked_for_destruction?)
                    .sum(&:calculated_cost)
                    .round(2)
  end

  def calculate_profitability
    self.profitability = if sale_price.to_d.zero?
      0.to_d
    else
      ((sale_price.to_d - cost.to_d) / sale_price.to_d).round(4)
    end
  end

  def type_cannot_change
    return unless persisted? && will_save_change_to_type?

    errors.add(:type, "no puede cambiarse después de crear el platillo")
  end

  def cost_or_discard_changed?
    saved_change_to_cost? || saved_change_to_discarded_at?
  end

  def recalculate_combos_total_cost
    combo_ids = DishCombo.where(dish_id: id).select(:combo_id)
    Combo.where(id: combo_ids).find_each(&:recalculate_total_cost!)
  end

  def stock_consistency_by_type
    case type
    when "recipe"
      errors.add(:stock, "debe ser nulo para platillos de receta") if stock.present?
      errors.add(:stock_min, "debe ser nulo para platillos de receta") if stock_min.present?
    when "resale"
      errors.add(:stock, "no puede ser nulo para platillos de reventa") if stock.nil?
    end
  end
end