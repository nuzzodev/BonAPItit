class PurchaseDetail < ApplicationRecord
  belongs_to :purchase, inverse_of: :purchase_details
  belongs_to :ingredient, inverse_of: :purchase_details
  belongs_to :measure, inverse_of: :purchase_details

  validates :quantity, :base_quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost_purchase, :unit_cost_base,
            presence: true, numericality: { greater_than_or_equal_to: 0 }
end
