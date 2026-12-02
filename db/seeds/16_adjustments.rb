# db/seeds/16_adjustments.rb
require "bigdecimal"

gerente = User.kept.find_by!(email: "gerente@bonapitit.local")

# Ajuste positivo: sobrante de arroz
if StockMovement.where(type: "adjustment_positive").none?
  StockMovements::Adjust.call(
    ingredient: Ingredient.kept.find_by!(name: "Arroz"),
    measure:    Measure.find_by!(type: "mass", name: "kilogramo"),
    quantity:   1.5,
    reason:     "Conteo físico mensual: sobrante",
    created_by: gerente
  )
  puts "    ✓ Ajuste positivo"
end

# Ajuste negativo: faltante de harina
if StockMovement.where(type: "adjustment_negative").none?
  StockMovements::Adjust.call(
    ingredient: Ingredient.kept.find_by!(name: "Harina de maíz"),
    measure:    Measure.find_by!(type: "mass", name: "kilogramo"),
    quantity:   -0.5,
    reason:     "Faltante por evaporación",
    created_by: gerente
  )
  puts "    ✓ Ajuste negativo"
end

puts "  ✓ Ajustes: #{StockMovement.where(type: %w[adjustment_positive adjustment_negative]).count}"
