# app/models/combo.rb
class Combo < ApplicationRecord
  include Discard::Model
  include HasImages
  audited

  has_many :dish_combos, inverse_of: :combo
  has_many :dishes, through: :dish_combos
  has_many :order_details, inverse_of: :combo
  has_many :sale_price_histories, inverse_of: :combo

  # Fase 8: el controller `combos_controller.rb` crea/edita con
  # `dish_combos_attributes`. Sin esto, `Combo.new(attrs_con_nested)`
  # lanza `UnknownAttributeError`.
  accepts_nested_attributes_for :dish_combos, allow_destroy: true

  before_validation :calculate_total_cost

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :sale_price, presence: true, numericality: { greater_than_or_equal_to: 0 }

  def recalculate_total_cost!
    update_column(:total_cost, calculated_total_cost)
  end

  private

  def calculate_total_cost
    self.total_cost = calculated_total_cost
  end

  def calculated_total_cost
    dish_combos.joins(:dish)
               .where(dishes: { discarded_at: nil })
               .sum("dishes.cost * dish_combos.quantity")
  end
end