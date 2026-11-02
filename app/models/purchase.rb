class Purchase < ApplicationRecord
  include Discard::Model

  ANNULLABLE_WINDOW = 1.day

  belongs_to :supplier, inverse_of: :purchases
  belongs_to :payment_type, optional: true, inverse_of: :purchases

  has_many :purchase_details, inverse_of: :purchase

  before_discard :ensure_annullable
  before_discard :ensure_stock_reversed
  after_discard :remove_price_histories

  validates :date, presence: true
  validates :invoice_number,
            uniqueness: {
              scope: :supplier_id,
              conditions: -> { where(discarded_at: nil).where.not(invoice_number: nil) }
            },
            allow_nil: true

  def annullable?
    loaded_at = [ created_at, purchase_details.maximum(:created_at) ].compact.max
    loaded_at.present? && loaded_at >= ANNULLABLE_WINDOW.ago
  end

  def annul!(created_by: nil)
    Purchases::Annul.call(self, created_by: created_by)
  end

  private

  def ensure_annullable
    return if annullable?

    errors.add(:base, "solo se puede anular una compra dentro del día siguiente a su carga")
    throw :abort
  end

  def ensure_stock_reversed
    unbalanced = purchase_details.any? do |detail|
      next false unless StockMovement.where(reference: detail, type: "purchase").where("base_quantity > 0").exists?

      StockMovement.where(reference: detail, type: "purchase").sum(:base_quantity) != 0
    end
    return unless unbalanced

    errors.add(:base, "primero debe reversarse el stock de la compra")
    throw :abort
  end

  def remove_price_histories
    detail_ids = purchase_details.select(:id)

    IngredientPriceHistory.where(origin: "purchase")
                          .where("reference_id IN (?) OR reference_id = ?", detail_ids, id)
                          .destroy_all
  end
end
