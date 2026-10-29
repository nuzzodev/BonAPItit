class Purchase < ApplicationRecord
  include Discard::Model

  STATUSES = %w[draft received cancelled].freeze

  belongs_to :supplier, inverse_of: :purchases
  belongs_to :payment_type, optional: true, inverse_of: :purchases

  has_many :purchase_details, inverse_of: :purchase

  validates :date, presence: true
  validates :status, presence: true, length: { maximum: 30 }, inclusion: { in: STATUSES }
  validates :invoice_number,
            uniqueness: {
              scope: :supplier_id,
              conditions: -> { where(discarded_at: nil).where.not(invoice_number: nil) }
            },
            allow_nil: true
end
