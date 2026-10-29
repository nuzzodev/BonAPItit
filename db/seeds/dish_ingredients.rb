if DishIngredient.none?
  ingredients = Ingredient.all.to_a

  Dish.where(type: "recipe").find_each do |dish|
    ingredients.sample(rand(3..6)).each do |ingredient|
      DishIngredient.create!(
        dish: dish,
        ingredient: ingredient,
        usable_quantity: rand(0.1..5.0).round(3),
        measure: ingredient.base_measure,
        yield_pct: rand(0.70..1.0).round(4)
      )
    end
  end
end
