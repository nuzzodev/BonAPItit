if Waste.none?
  ingredients = Ingredient.all.to_a
  users = User.all.to_a
  statuses = %w[pending pending approved rejected]
  waste_count = 200

  waste_count.times do
    ingredient = ingredients.sample
    measure = ingredient.base_measure
    factor = measure.factor_base.to_f
    quantity = rand(0.5..10.0).round(3)
    base_quantity = (quantity * factor).round(6)
    unit_cost_base = rand(0.1..5.0).round(6)
    status = statuses.sample

    Waste.create!(
      ingredient: ingredient,
      date: Faker::Time.between(from: 120.days.ago, to: Time.current),
      quantity: quantity,
      measure: measure,
      base_quantity: base_quantity,
      unit_cost_base: unit_cost_base,
      value: (base_quantity * unit_cost_base).round(2),
      type: Waste::TYPES.sample,
      reason: Faker::Lorem.sentence,
      status: status,
      reported_by: users.sample,
      approved_by: status == "approved" ? users.sample : nil
    )
  end
end
