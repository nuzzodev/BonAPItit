# app/models/setting.rb
class Setting < ApplicationRecord
  audited

  validates :key, presence: true, uniqueness: true

  # Setting["tax_rate"] => "0.16" (string crudo de value).
  def self.[](key)
    find_by(key: key.to_s)&.value
  end

  # Setting["tax_rate"].to_d no funciona si key no existe; estos helpers sí.
  def self.value(key)
    self[key]
  end

  def self.value_to_d(key, default = 0.to_d)
    raw = self[key]
    raw.present? ? raw.to_d : default.to_d
  end

  def self.value_to_bool(key, default = false)
    raw = self[key]
    return default if raw.blank?

    ActiveModel::Type::Boolean.new.cast(raw)
  end

  def self.tax_rate
    value_to_d("tax_rate", 0.to_d)
  end

  def self.restaurant_name
    self["restaurant_name"].presence || "BonAPItit"
  end

  def self.theme
    self["theme"].presence
  end

  # Permite setting[:key], setting[:value], setting["value"], etc.
  def [](attribute)
    read_attribute(attribute)
  end

  def value_to_d(default = 0.to_d)
    value.present? ? value.to_d : default.to_d
  end

  def value_to_bool(default = false)
    return default if value.blank?

    ActiveModel::Type::Boolean.new.cast(value)
  end
end
