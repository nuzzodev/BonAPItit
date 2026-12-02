# app/models/supplier.rb
class Supplier < ApplicationRecord
  include Discard::Model
  include HasVenezuelanDocument
  include HasVenezuelanPhone
  audited

  has_many :purchases, inverse_of: :supplier

  has_venezuelan_document :rif
  validates :rif,
            presence: true,
            uniqueness: { conditions: -> { where(discarded_at: nil) } },
            format: {
              with: HasVenezuelanDocument::DOCUMENT_NUMBER_FORMAT,
              message: "debe tener formato venezolano (V-, E-, J-, P- o G- seguido de 6 a 9 dígitos)"
            }

  validates :phone,
          format: {
            with: HasVenezuelanPhone::PHONE_FORMAT,
            message: "no es un teléfono venezolano válido"
          },
          allow_blank: true

  validates :phone_secondary,
            format: {
              with: HasVenezuelanPhone::PHONE_FORMAT,
              message: "no es un teléfono venezolano válido"
            },
            allow_blank: true
    validates :name, presence: true

  
end