class Dish < ApplicationRecord
  include Discard::Model

  self.inheritance_column = nil

  TYPES = %w[recipe resale].freeze

  has_many :dish_combos, inverse_of: :dish
  has_many :combos, through: :dish_combos
  has_many :dish_ingredients, inverse_of: :dish
  has_many :ingredients, through: :dish_ingredients
  has_many :order_details, inverse_of: :dish
  has_many :sale_price_histories, inverse_of: :dish

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :type, presence: true, length: { maximum: 20 }, inclusion: { in: TYPES }
  validates :sale_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :stock_consistency_by_type

  private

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
