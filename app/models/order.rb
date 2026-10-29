class Order < ApplicationRecord
  STATUSES = %w[open in_preparation served paid closed cancelled].freeze

  belongs_to :customer, optional: true, inverse_of: :orders
  belongs_to :user, inverse_of: :orders

  has_many :order_details, inverse_of: :order
  has_many :payment_details, inverse_of: :order

  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validates :opened_at, presence: true
  validates :subtotal, :tax, :tip, :total,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
end
