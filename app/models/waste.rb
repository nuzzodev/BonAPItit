class Waste < ApplicationRecord
  include Discard::Model

  self.inheritance_column = nil

  TYPES = %w[production expiration shortage adjustment].freeze
  STATUSES = %w[pending approved rejected].freeze

  belongs_to :ingredient, inverse_of: :wastes
  belongs_to :measure, inverse_of: :wastes
  belongs_to :reported_by, class_name: "User", optional: true, inverse_of: :reported_wastes
  belongs_to :approved_by, class_name: "User", optional: true, inverse_of: :approved_wastes

  validates :date, presence: true
  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_base, presence: true, numericality: true
  validates :value, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :type, presence: true, length: { maximum: 30 }, inclusion: { in: TYPES }
  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
end
