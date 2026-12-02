# db/seeds/06_ingredients.rb
# La medida base del ingrediente define la unidad en la que se lleva el stock.
# Se recomienda usar la unidad base del sistema (gramo, mililitro o unidad).
# Compras, recetas, mermas y ajustes convierten cantidades y precios a esa
# unidad tomando en cuenta Measure#factor_base.
INGREDIENTS = [
  { name: "Harina de maíz",     base_type: "mass",   base_name: "gramo", category: "Secos",    perishable: false },
  { name: "Queso blanco",       base_type: "mass",   base_name: "gramo", category: "Lácteos",  perishable: true,  shelf_life_days: 7 },
  { name: "Carne de res",       base_type: "mass",   base_name: "gramo", category: "Carnes",   perishable: true,  shelf_life_days: 3 },
  { name: "Pollo",              base_type: "mass",   base_name: "gramo", category: "Carnes",   perishable: true,  shelf_life_days: 3 },
  { name: "Cerdo",              base_type: "mass",   base_name: "gramo", category: "Carnes",   perishable: true,  shelf_life_days: 3 },
  { name: "Aguacate",           base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 5 },
  { name: "Tomate",             base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 7 },
  { name: "Cebolla",            base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 15 },
  { name: "Ajo",                base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 30 },
  { name: "Pimentón",           base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 10 },
  { name: "Plátano",            base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 10 },
  { name: "Lechuga",            base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 5 },
  { name: "Caraotas negras",    base_type: "mass",   base_name: "gramo", category: "Granos",   perishable: false },
  { name: "Arroz",              base_type: "mass",   base_name: "gramo", category: "Granos",   perishable: false },
  { name: "Aceite vegetal",     base_type: "volume", base_name: "mililitro",     category: "Secos",    perishable: false },
  { name: "Sal",                base_type: "mass",   base_name: "gramo", category: "Secos",    perishable: false },
  { name: "Agua",               base_type: "volume", base_name: "mililitro",     category: "Bebidas",  perishable: false },
  { name: "Refresco lata",      base_type: "unit",   base_name: "unidad",    category: "Bebidas",  perishable: false },
  { name: "Café molido",        base_type: "mass",   base_name: "gramo", category: "Bebidas",  perishable: false },
  { name: "Pan de hamburguesa", base_type: "unit",   base_name: "unidad",    category: "Panadería",perishable: true,  shelf_life_days: 4 },
  { name: "Papa",               base_type: "mass",   base_name: "gramo", category: "Verduras", perishable: true,  shelf_life_days: 20 }
]

INGREDIENTS.each do |attrs|
  base_measure = Measure.find_by!(type: attrs[:base_type], name: attrs[:base_name])

  Ingredient.kept.find_or_create_by!(name: attrs[:name]) do |ingredient|
    ingredient.base_measure   = base_measure
    ingredient.category       = attrs[:category]
    ingredient.perishable     = attrs[:perishable]
    ingredient.shelf_life_days = attrs[:shelf_life_days]
    ingredient.stock          = 0
  end
end

puts "  ✓ Ingredientes: #{Ingredient.count}"