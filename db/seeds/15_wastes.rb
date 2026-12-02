# db/seeds/15_wastes.rb
require "bigdecimal"

cocinero = User.kept.find_by!(email: "cocinero@bonapitit.local")
gerente  = User.kept.find_by!(email: "gerente@bonapitit.local")

# Merma 1: pending (tomate vencido)
if Waste.kept.where(status: "pending").none?
  Wastes::Create.call(
    reported_by: cocinero,
    date:        Time.current,
    type:        "expiration",
    reason:      "Tomate vencido en refrigerador",
    ingredient:  Ingredient.kept.find_by!(name: "Tomate"),
    measure:     Measure.find_by!(type: "mass", name: "kilogramo"),
    quantity:    0.5
  )
  puts "    ✓ Merma pending"
end

# Merma 2: approved (queso en mal estado, aprobada por gerente)
if Waste.kept.where(status: "approved").none?
  waste = Wastes::Create.call(
    reported_by: cocinero,
    date:        1.day.ago,
    type:        "expiration",
    reason:      "Queso en mal estado",
    ingredient:  Ingredient.kept.find_by!(name: "Queso blanco"),
    measure:     Measure.find_by!(type: "mass", name: "kilogramo"),
    quantity:    0.3
  )
  Wastes::Approve.call(waste: waste, approved_by: gerente)
  puts "    ✓ Merma approved"
end

puts "  ✓ Mermas: #{Waste.kept.count} (pending: #{Waste.kept.where(status: 'pending').count}, approved: #{Waste.kept.where(status: 'approved').count})"
