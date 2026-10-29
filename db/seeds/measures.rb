measure_rows = [
  { type: "weight", name: "gramo", abbreviation: "g", factor_base: 1, is_base: true },
  { type: "weight", name: "kilogramo", abbreviation: "kg", factor_base: 1000, is_base: false },
  { type: "volume", name: "mililitro", abbreviation: "ml", factor_base: 1, is_base: true },
  { type: "volume", name: "litro", abbreviation: "l", factor_base: 1000, is_base: false },
  { type: "unit", name: "unidad", abbreviation: "und", factor_base: 1, is_base: true },
  { type: "unit", name: "docena", abbreviation: "doc", factor_base: 12, is_base: false },
  { type: "length", name: "centímetro", abbreviation: "cm", factor_base: 1, is_base: true },
  { type: "length", name: "metro", abbreviation: "m", factor_base: 100, is_base: false }
]

measure_rows.each do |attributes|
  Measure.find_or_create_by!(type: attributes[:type], name: attributes[:name]) do |measure|
    measure.abbreviation = attributes[:abbreviation]
    measure.factor_base = attributes[:factor_base]
    measure.is_base = attributes[:is_base]
  end
end
