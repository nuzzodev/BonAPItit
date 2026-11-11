# app/models/concerns/has_venezuelan_document.rb
module HasVenezuelanDocument
  extend ActiveSupport::Concern

  DOCUMENT_PREFIXES = %w[V E J P G].freeze
  DOCUMENT_NUMBER_FORMAT = /\A[VEJPG]-\d{6,9}\z/i

  included do
    class_attribute :venezuelan_document_attribute, instance_writer: false,
                    default: :document_number
    before_validation :normalize_venezuelan_document
  end

  class_methods do
    def has_venezuelan_document(attribute = :document_number)
      self.venezuelan_document_attribute = attribute
    end

    def split_document_number(value)
      return [ nil, nil ] if value.blank?
      normalized = value.to_s.strip.upcase.delete(".")
      if normalized =~ /\A([VEJPG])-?(\d{6,9})\z/
        [ $1, $2 ]
      else
        [ nil, normalized.gsub(/\D/, "") ]
      end
    end
  end

  def document_prefix
    self.class.split_document_number(send(self.class.venezuelan_document_attribute)).first
  end

  def document_number_without_prefix
    self.class.split_document_number(send(self.class.venezuelan_document_attribute)).last
  end

  private

  def normalize_venezuelan_document
    attr = self.class.venezuelan_document_attribute
    value = send(attr)
    return if value.blank?
    normalized = value.to_s.strip.upcase.delete(".")
    normalized = normalized.sub(/\A([VEJPG])(?=\d)/, '\1-')
    send("#{attr}=", normalized)
  end
end