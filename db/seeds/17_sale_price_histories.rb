# db/seeds/17_sale_price_histories.rb
gerente = User.kept.find_by!(email: "gerente@bonapitit.local")

# El servicio está implementado en app/services/sale_price_histories/price.rb
# pero define la constante SalePriceHistories::Create. Se carga explícitamente
# para que el seeder funcione sin renombrar el archivo del servicio.
unless SalePriceHistories.const_defined?(:Create, false)
  load Rails.root.join("app/services/sale_price_histories/price.rb")
end

# Dish: subir precio de arepa
arepa = Dish.kept.find_by!(name: "Arepa con queso")
if SalePriceHistory.where(dish: arepa).none?
  SalePriceHistories::Create.call(
    dish:       arepa,
    new_price:  4.00,
    reason:     "Ajuste por inflación",
    changed_by: gerente
  )
  puts "    ✓ Cambio de precio dish"
end

# Combo: bajar precio de combo tequeños + agua
combo_tequeños = Combo.kept.find_by!(name: "Combo tequeños + agua")
if SalePriceHistory.where(combo: combo_tequeños).none?
  SalePriceHistories::Create.call(
    combo:      combo_tequeños,
    new_price:  4.00,
    reason:     "Promoción de temporada",
    changed_by: gerente
  )
  puts "    ✓ Cambio de precio combo"
end

# Dish: subir precio de hamburguesa
hamburguesa = Dish.kept.find_by!(name: "Hamburguesa criolla")
if SalePriceHistory.where(dish: hamburguesa).none?
  SalePriceHistories::Create.call(
    dish:       hamburguesa,
    new_price:  8.00,
    reason:     "Ajuste por costo de carne",
    changed_by: gerente
  )
  puts "    ✓ Cambio de precio dish 2"
end

puts "  ✓ Historiales de precio: #{SalePriceHistory.count}"
