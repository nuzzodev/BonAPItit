class Customer < ApplicationRecord
  include Discard::Model

  has_many :orders, inverse_of: :customer

  validates :full_name, presence: true
  validates :document_number,
            uniqueness: { conditions: -> { where(discarded_at: nil).where.not(document_number: nil) } },
            allow_nil: true
end
