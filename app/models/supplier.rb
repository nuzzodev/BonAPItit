class Supplier < ApplicationRecord
  include Discard::Model
  include HasVenezuelanDocument
  include HasVenezuelanPhone
  audited

  RIF_FORMAT = /\A[VEJPG]-?\d{6,9}\z/i

  has_many :purchases, inverse_of: :supplier

  before_validation :normalize_rif

  validates :rif,
            presence: true,
            uniqueness: { conditions: -> { where(discarded_at: nil) } },
            format: { with: RIF_FORMAT, message: "debe tener formato venezolano (V-, E- o J- seguido de 6 a 9 dígitos)" }
  validates :name, presence: true

  private

  def normalize_rif
    return if rif.blank?

    normalized = rif.to_s.strip.upcase.delete(".")
    normalized = normalized.sub(/\A([VEJ])(?=\d)/, '\1-')
    self.rif = normalized
  end
end