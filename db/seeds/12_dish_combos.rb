# db/seeds/12_dish_combos.rb
COMBO_DISHES = {
  "Combo arepa + refresco" => [
    { dish_name: "Arepa con queso", quantity: 1 },
    { dish_name: "Refresco lata",   quantity: 1 }
  ],
  "Combo tequeños + agua" => [
    { dish_name: "Tequeños (4 unidades)", quantity: 1 },
    { dish_name: "Botella de agua",       quantity: 1 }
  ],
  "Combo hamburguesa + refresco" => [
    { dish_name: "Hamburguesa criolla", quantity: 1 },
    { dish_name: "Refresco lata",       quantity: 1 }
  ]
}

COMBO_DISHES.each do |combo_name, items|
  combo = Combo.kept.find_by!(name: combo_name)

  items.each do |attrs|
    dish = Dish.kept.find_by!(name: attrs[:dish_name])

    dish_combo = combo.dish_combos.find_or_initialize_by(dish: dish)
    dish_combo.quantity = attrs[:quantity]
    dish_combo.save!
  end
end

puts "  ✓ DishCombos: #{DishCombo.count}"
