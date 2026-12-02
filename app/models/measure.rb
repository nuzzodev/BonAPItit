# app/models/measure.rb
class Measure < ApplicationRecord
  audited

  self.inheritance_column = nil

  has_many :ingredients, foreign_key: :base_measure_id, inverse_of: :base_measure
  has_many :dish_ingredients, inverse_of: :measure
  has_many :purchase_details, inverse_of: :measure
  has_many :wastes, inverse_of: :measure
  has_many :stock_movements, inverse_of: :measure

  validates :name, presence: true, uniqueness: { scope: :type }
  validates :abbreviation, presence: true, length: { maximum: 20 }
  validates :type, presence: true, length: { maximum: 50 }
  validates :type, uniqueness: { scope: :type, conditions: -> { where(is_base: true) } }, if: :is_base?
  validates :factor_base, presence: true, numericality: { greater_than: 0 }
  validates :is_base, inclusion: { in: [ true, false ] }
end