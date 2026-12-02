# db/seeds/04_settings.rb
SETTINGS = [
  { key: "restaurant_name", value: "BonAPItit",    description: "Nombre del restaurante." },
  { key: "theme",           value: "oliva",       description: "Tema visual activo." },
  { key: "tax_rate",        value: "0.16",         description: "Tasa de impuesto como fracción (0.16 = 16%)." }
]

SETTINGS.each do |attrs|
  Setting.find_or_create_by!(key: attrs[:key]) do |setting|
    setting.value       = attrs[:value]
    setting.description = attrs[:description]
  end
end

puts "  ✓ Settings: #{Setting.count}"