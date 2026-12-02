# app/models/payment_type.rb
class PaymentType < ApplicationRecord
  include Discard::Model
  audited

  has_many :payment_details, inverse_of: :payment_type
  has_many :purchases, inverse_of: :payment_type

  validates :name, presence: true, uniqueness: { conditions: -> { where(discarded_at: nil) } }

  def kept?
    !discarded?
  end
end