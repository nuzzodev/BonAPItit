class DishCombo < ApplicationRecord
  belongs_to :dish, inverse_of: :dish_combos
  belongs_to :combo, inverse_of: :dish_combos

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :combo_id, uniqueness: { scope: :dish_id }
end
