# db/seeds/02_measures.rb
MEASURES = [
  # Masa (base: gramo)
  { type: "mass",   name: "gramo",     abbreviation: "g",   factor_base: 1.0,    is_base: true },
  { type: "mass",   name: "kilogramo", abbreviation: "kg",  factor_base: 1000.0, is_base: false },

  # Volumen (base: mililitro)
  { type: "volume", name: "mililitro", abbreviation: "ml",  factor_base: 1.0,    is_base: true },
  { type: "volume", name: "litro",     abbreviation: "L",   factor_base: 1000.0, is_base: false },

  # Unidad (base: unidad)
  { type: "unit",   name: "unidad",    abbreviation: "u",   factor_base: 1.0,    is_base: true },
  { type: "unit",   name: "docena",    abbreviation: "doc", factor_base: 12.0,   is_base: false },

  # Longitud (base: centímetro)
  { type: "length", name: "centímetro", abbreviation: "cm", factor_base: 1.0,    is_base: true },
  { type: "length", name: "metro",      abbreviation: "m",  factor_base: 100.0,  is_base: false }
]

MEASURES.each do |attrs|
  Measure.find_or_create_by!(type: attrs[:type], name: attrs[:name]) do |measure|
    measure.abbreviation = attrs[:abbreviation]
    measure.factor_base  = attrs[:factor_base]
    measure.is_base      = attrs[:is_base]
  end
end

puts "  ✓ Medidas: #{Measure.count}"