class StockMovement < ApplicationRecord
  self.inheritance_column = nil

  TYPES = %w[
    purchase
    sale_consumption
    waste
    adjustment_positive
    adjustment_negative
    resale_entry
    resale_exit
  ].freeze

  belongs_to :ingredient, inverse_of: :stock_movements
  belongs_to :measure, inverse_of: :stock_movements
  belongs_to :created_by, class_name: "User", optional: true, inverse_of: :stock_movements
  belongs_to :reference, polymorphic: true, optional: true

  validates :quantity, :base_quantity, presence: true, numericality: true
  validates :date, presence: true
  validates :type, presence: true, length: { maximum: 40 }, inclusion: { in: TYPES }
  validates :reference_type, length: { maximum: 50 }, allow_nil: true
end
