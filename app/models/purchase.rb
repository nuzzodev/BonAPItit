# app/models/purchase.rb
class Purchase < ApplicationRecord
  include Discard::Model

  ANNULLABLE_WINDOW = 1.day
  ENTRY_MOVEMENT_TYPES = %w[purchase resale_entry].freeze

  belongs_to :supplier, inverse_of: :purchases
  belongs_to :payment_type, inverse_of: :purchases

  has_many :purchase_details, inverse_of: :purchase

  before_discard :ensure_annullable
  before_discard :ensure_stock_reversed
  after_discard :remove_price_histories

  validates :date, presence: true
  validate :payment_type_must_be_kept
  validates :invoice_number,
            uniqueness: {
              scope: :supplier_id,
              conditions: -> { where(discarded_at: nil).where.not(invoice_number: nil) }
            },
            allow_nil: true

  def annullable?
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

  def payment_type_must_be_kept
    return if payment_type.nil?
    return if payment_type.kept?

    errors.add(:payment_type, "no puede estar descartado")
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
    detail_ids = PurchaseDetail.where(purchase_id: id).select(:id)

    # Anular una compra elimina su historial de precios. Es la única baja
    # interna permitida en el ledger; el bypass queda acotado a este bloque.
    ImmutableLedger.allow_changes do
      IngredientPriceHistory.where(origin: "purchase")
                            .where(reference_id: detail_ids)
                            .destroy_all
    end
  end
end
