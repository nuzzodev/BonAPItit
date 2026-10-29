if DishCombo.none?
  dishes = Dish.all.to_a

  Combo.find_each do |combo|
    dishes.sample(rand(2..4)).each do |dish|
      DishCombo.create!(
        dish: dish,
        combo: combo,
        quantity: rand(1..3)
      )
    end
  end
end
