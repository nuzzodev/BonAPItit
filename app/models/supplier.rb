class Supplier < ApplicationRecord
  include Discard::Model

  has_many :purchases, inverse_of: :supplier

  validates :rif, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }
  validates :name, presence: true
end
