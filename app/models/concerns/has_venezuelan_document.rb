module HasVenezuelanDocument
  extend ActiveSupport::Concern

  # Prefijos válidos: V (venezolano), E (extranjero), J (jurídico),
  #                    P (pasaporte), G (gobierno)
  DOCUMENT_PREFIXES = %w[V E J P G].freeze
  DOCUMENT_NUMBER_FORMAT = /\A[VEJPG]-?\d{6,9}\z/i

  class_methods do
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
    self.class.split_document_number(document_number_or_rif).first
  end

  def document_number_without_prefix
    self.class.split_document_number(document_number_or_rif).last
  end

  private

  def document_number_or_rif
    respond_to?(:document_number) ? document_number : rif
  end
end