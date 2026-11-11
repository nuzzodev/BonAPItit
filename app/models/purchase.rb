class Purchase < ApplicationRecord
  include Discard::Model

  ANNULLABLE_WINDOW = 1.day
  ENTRY_MOVEMENT_TYPES = %w[purchase resale_entry].freeze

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
    # FIX Rails 8.1.4: CollectionProxy#maximum puede fallar (has_query_constraints?).
    last_detail_at = PurchaseDetail.where(purchase_id: id).maximum(:created_at)
    loaded_at = [ created_at, last_detail_at ].compact.max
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
      movements = StockMovement.where(reference: detail, type: ENTRY_MOVEMENT_TYPES)
      next false unless movements.where("base_quantity > 0").exists?

      movements.sum(:base_quantity) != 0
    end
    return unless unbalanced

    errors.add(:base, "primero debe reversarse el stock de la compra")
    throw :abort
  end

  def remove_price_histories
    # FIX Rails 8.1.4: CollectionProxy#select puede fallar. Usar Relation.
    # Además, reference_id en IngredientPriceHistory siempre apunta al
    # PurchaseDetail (nunca al Purchase). El OR anterior era código muerto.
    detail_ids = PurchaseDetail.where(purchase_id: id).select(:id)

    IngredientPriceHistory.where(origin: "purchase")
                          .where(reference_id: detail_ids)
                          .destroy_all
  end
end