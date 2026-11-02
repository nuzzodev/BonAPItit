class Purchase < ApplicationRecord
  include Discard::Model

  ANNULLABLE_WINDOW = 1.day

  belongs_to :supplier, inverse_of: :purchases
  belongs_to :payment_type, optional: true, inverse_of: :purchases

  has_many :purchase_details, inverse_of: :purchase

  before_discard :ensure_annullable
  after_discard :remove_price_histories

  validates :date, presence: true
  validates :invoice_number,
            uniqueness: {
              scope: :supplier_id,
              conditions: -> { where(discarded_at: nil).where.not(invoice_number: nil) }
            },
            allow_nil: true

  def annullable?
    created_at.present? && created_at >= ANNULLABLE_WINDOW.ago
  end

  def annul!
    unless annullable?
      errors.add(:base, "solo se puede anular una compra dentro del día siguiente a su carga")
      raise ActiveRecord::RecordInvalid.new(self)
    end

    discard!
  end

  private

  def ensure_annullable
    return if annullable?

    errors.add(:base, "solo se puede anular una compra dentro del día siguiente a su carga")
    throw :abort
  end

  def remove_price_histories
    detail_ids = purchase_details.select(:id)

    IngredientPriceHistory.where(origin: "purchase")
                          .where("reference_id IN (?) OR reference_id = ?", detail_ids, id)
                          .destroy_all
  end
end
