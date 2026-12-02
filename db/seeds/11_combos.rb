# db/seeds/11_combos.rb
COMBOS = [
  { name: "Combo arepa + refresco",         sale_price: 4.50 },
  { name: "Combo tequeños + agua",          sale_price: 4.50 },
  { name: "Combo hamburguesa + refresco",   sale_price: 8.50 }
]

COMBOS.each do |attrs|
  Combo.kept.find_or_create_by!(name: attrs[:name]) do |combo|
    combo.sale_price = attrs[:sale_price]
  end
end

puts "  ✓ Combos: #{Combo.count}"