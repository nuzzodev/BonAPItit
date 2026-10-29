if StockMovement.none?
  ingredients = Ingredient.all.to_a
  users = User.all.to_a
  purchases = Purchase.all.to_a
  wastes = Waste.all.to_a
  resale_dishes = Dish.where(type: "resale").to_a
  orders = Order.all.to_a
  outgoing_types = %w[sale_consumption waste adjustment_negative resale_exit]
  movement_count = 800

  movement_count.times do
    ingredient = ingredients.sample
    measure = ingredient.base_measure
    factor = measure.factor_base.to_f
    type = StockMovement::TYPES.sample
    sign = outgoing_types.include?(type) ? -1 : 1
    quantity = (rand(0.1..20.0) * sign).round(3)
    base_quantity = (quantity * factor).round(6)
    unit_cost_base = rand(0.1..5.0).round(6)

    reference = case type
    when "purchase" then purchases.sample
    when "waste" then wastes.sample
    when "sale_consumption" then orders.sample
    when "resale_entry", "resale_exit" then resale_dishes.sample
    end

    StockMovement.create!(
      ingredient: ingredient,
      type: type,
      quantity: quantity,
      measure: measure,
      base_quantity: base_quantity,
      unit_cost_base: unit_cost_base,
      value: (base_quantity.abs * unit_cost_base).round(2),
      reference: reference,
      date: Faker::Time.between(from: 180.days.ago, to: Time.current),
      created_by: users.sample,
      notes: rand < 0.2 ? Faker::Lorem.sentence : nil
    )
  end
end
