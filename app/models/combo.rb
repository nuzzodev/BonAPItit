class Combo < ApplicationRecord
  include Discard::Model

  has_many :dish_combos, inverse_of: :combo
  has_many :dishes, through: :dish_combos
  has_many :order_details, inverse_of: :combo
  has_many :sale_price_histories, inverse_of: :combo

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :sale_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
end
