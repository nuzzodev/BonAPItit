# db/seeds/09_dishes.rb
RECIPE_DISHES = [
  { name: "Arepa con queso",         category: "Entradas",    sale_price: 3.50 },
  { name: "Empanada de queso",       category: "Entradas",    sale_price: 2.50 },
  { name: "Pabellón criollo",        category: "Platos fuertes", sale_price: 8.50 },
  { name: "Tequeños (4 unidades)",   category: "Entradas",    sale_price: 4.00 },
  { name: "Hamburguesa criolla",     category: "Platos fuertes", sale_price: 7.00 }
]

RESALE_DISHES = [
  { name: "Refresco lata",     category: "Bebidas", sale_price: 1.50, stock: 0, stock_min: 12 },
  { name: "Botella de agua",   category: "Bebidas", sale_price: 1.00, stock: 0, stock_min: 12 },
  { name: "Cerveza artesanal", category: "Bebidas", sale_price: 3.00, stock: 0, stock_min: 6  },
  { name: "Café para llevar",  category: "Bebidas", sale_price: 1.50, stock: 0, stock_min: 20 },
  { name: "Postre del día",    category: "Postres", sale_price: 2.50, stock: 0, stock_min: 5  }
]

RECIPE_DISHES.each do |attrs|
  Dish.kept.find_or_create_by!(name: attrs[:name]) do |dish|
    dish.type        = "recipe"
    dish.category    = attrs[:category]
    dish.sale_price  = attrs[:sale_price]
    dish.cost        = 0
  end
end

RESALE_DISHES.each do |attrs|
  Dish.kept.find_or_create_by!(name: attrs[:name]) do |dish|
    dish.type       = "resale"
    dish.category   = attrs[:category]
    dish.sale_price = attrs[:sale_price]
    dish.cost       = 0
    dish.stock      = attrs[:stock]
    dish.stock_min  = attrs[:stock_min]
  end
end

puts "  ✓ Platos: #{Dish.count} (recipe: #{Dish.where(type: 'recipe').count}, resale: #{Dish.where(type: 'resale').count})"