class IngredientPriceHistory < ApplicationRecord
  ORIGINS = %w[purchase manual_adjustment].freeze

  belongs_to :ingredient, inverse_of: :ingredient_price_histories

  validates :base_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :effective_date, presence: true
  validates :origin, presence: true, length: { maximum: 30 }, inclusion: { in: ORIGINS }
end
