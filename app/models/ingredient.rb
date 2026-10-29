class Ingredient < ApplicationRecord
  include Discard::Model

  belongs_to :base_measure, class_name: "Measure", inverse_of: :ingredients

  has_many :dish_ingredients, inverse_of: :ingredient
  has_many :dishes, through: :dish_ingredients
  has_many :ingredient_price_histories, inverse_of: :ingredient
  has_many :purchase_details, inverse_of: :ingredient
  has_many :stock_movements, inverse_of: :ingredient
  has_many :wastes, inverse_of: :ingredient

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :stock, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :perishable, inclusion: { in: [ true, false ] }
end
