# app/models/customer.rb
class Customer < ApplicationRecord
  include Discard::Model
  include HasVenezuelanDocument
  include HasVenezuelanPhone
  audited

  has_many :orders, inverse_of: :customer

  before_validation :normalize_document_number

  validates :full_name, presence: true
  validates :document_number,
            uniqueness: { conditions: -> { where(discarded_at: nil).where.not(document_number: nil) } },
            presence: true,
            format: { with: HasVenezuelanDocument::DOCUMENT_NUMBER_FORMAT, message: "debe tener formato venezolano (V-, E- o J- seguido de 6 a 9 dígitos)" }
  validates :phone,
          format: { with: HasVenezuelanPhone::PHONE_FORMAT, message: "no es un teléfono venezolano válido" },
          allow_blank: true
  private

  def normalize_document_number
    return if document_number.blank?

    normalized = document_number.to_s.strip.upcase.delete(".")
    normalized = normalized.sub(/\A([VEJ])(?=\d)/, '\1-')
    self.document_number = normalized
  end
end