class PaymentDetail < ApplicationRecord
  belongs_to :payment_type, inverse_of: :payment_details
  belongs_to :order, inverse_of: :payment_details
  belongs_to :created_by, class_name: "User", optional: true, inverse_of: :payment_details

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :date, presence: true
end
