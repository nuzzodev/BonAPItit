# app/models/concerns/has_venezuelan_phone.rb
module HasVenezuelanPhone
  extend ActiveSupport::Concern

  PHONE_PREFIXES = %w[0414 0412 0422 0424 0416 0426].freeze
  PHONE_FORMAT = /\A(0414|0412|0422|0424|0416|0426)-?\d{7}\z/

  class_methods do
    def split_phone_number(value, prefixes = PHONE_PREFIXES)
      return [ nil, nil ] if value.blank?

      normalized = value.to_s.strip.delete(" ").delete("+").delete("-").delete(".")
      prefixes_sorted = prefixes.sort_by { |p| -p.length }

      prefixes_sorted.each do |prefix|
        if normalized.start_with?(prefix)
          number = normalized[prefix.length..]
          return [ prefix, number ] if number =~ /\A\d{7}\z/
        end
      end

      # Fallback: extraer primer prefijo encontrado y últimos 7 dígitos
      matched_prefix = prefixes_sorted.find { |p| normalized.include?(p) }
      if matched_prefix
        number = normalized.gsub(/\D/, "").delete_prefix(matched_prefix)
        return [ matched_prefix, number[-7..] || "" ]
      end

      [ nil, normalized.gsub(/\D/, "")[-7..] || "" ]
    end
  end
end