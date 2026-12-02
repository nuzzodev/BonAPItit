# db/seeds/10_dish_ingredients.rb
require "bigdecimal"

# Recetas: { dish_name => [{ ingredient_name:, measure_name:, measure_type:, quantity:, yield_pct: }] }
RECIPES = {
  "Arepa con queso" => [
    { ingredient_name: "Harina de maíz", measure_type: "mass",   measure_name: "kilogramo", quantity: 0.100, yield_pct: 1.0  },
    { ingredient_name: "Queso blanco",   measure_type: "mass",   measure_name: "kilogramo", quantity: 0.050, yield_pct: 0.95 },
    { ingredient_name: "Agua",           measure_type: "volume", measure_name: "litro",     quantity: 0.120, yield_pct: 1.0  },
    { ingredient_name: "Sal",            measure_type: "mass",   measure_name: "kilogramo", quantity: 0.002, yield_pct: 1.0  }
  ],
  "Empanada de queso" => [
    { ingredient_name: "Harina de maíz", measure_type: "mass",   measure_name: "kilogramo", quantity: 0.080, yield_pct: 1.0  },
    { ingredient_name: "Queso blanco",   measure_type: "mass",   measure_name: "kilogramo", quantity: 0.040, yield_pct: 0.95 },
    { ingredient_name: "Aceite vegetal", measure_type: "volume", measure_name: "litro",     quantity: 0.020, yield_pct: 1.0  }
  ],
  "Pabellón criollo" => [
    { ingredient_name: "Carne de res",    measure_type: "mass",   measure_name: "kilogramo", quantity: 0.150, yield_pct: 0.85 },
    { ingredient_name: "Arroz",           measure_type: "mass",   measure_name: "kilogramo", quantity: 0.100, yield_pct: 1.0  },
    { ingredient_name: "Caraotas negras", measure_type: "mass",   measure_name: "kilogramo", quantity: 0.080, yield_pct: 1.0  },
    { ingredient_name: "Plátano",         measure_type: "mass",   measure_name: "kilogramo", quantity: 0.100, yield_pct: 0.80 },
    { ingredient_name: "Aceite vegetal",  measure_type: "volume", measure_name: "litro",     quantity: 0.020, yield_pct: 1.0  }
  ],
  "Tequeños (4 unidades)" => [
    { ingredient_name: "Harina de maíz", measure_type: "mass",   measure_name: "kilogramo", quantity: 0.060, yield_pct: 1.0  },
    { ingredient_name: "Queso blanco",   measure_type: "mass",   measure_name: "kilogramo", quantity: 0.080, yield_pct: 0.95 },
    { ingredient_name: "Aceite vegetal", measure_type: "volume", measure_name: "litro",     quantity: 0.050, yield_pct: 1.0  }
  ],
  "Hamburguesa criolla" => [
    { ingredient_name: "Carne de res",       measure_type: "mass", measure_name: "kilogramo", quantity: 0.150, yield_pct: 0.90 },
    { ingredient_name: "Pan de hamburguesa", measure_type: "unit", measure_name: "unidad",    quantity: 1.0,   yield_pct: 1.0  },
    { ingredient_name: "Queso blanco",       measure_type: "mass", measure_name: "kilogramo", quantity: 0.030, yield_pct: 0.95 },
    { ingredient_name: "Tomate",             measure_type: "mass", measure_name: "kilogramo", quantity: 0.020, yield_pct: 0.95 },
    { ingredient_name: "Lechuga",            measure_type: "mass", measure_name: "kilogramo", quantity: 0.020, yield_pct: 0.95 }
  ]
}

RECIPES.each do |dish_name, ingredients|
  dish = Dish.kept.find_by!(name: dish_name)

  ingredients.each do |attrs|
    ingredient = Ingredient.kept.find_by!(name: attrs[:ingredient_name])
    measure    = Measure.find_by!(type: attrs[:measure_type], name: attrs[:measure_name])

    dish_ingredient = dish.dish_ingredients.find_or_initialize_by(ingredient: ingredient)
    dish_ingredient.measure         = measure
    dish_ingredient.usable_quantity = attrs[:quantity]
    dish_ingredient.yield_pct       = attrs[:yield_pct]
    dish_ingredient.save!
  end
end

puts "  ✓ DishIngredients: #{DishIngredient.count}"
