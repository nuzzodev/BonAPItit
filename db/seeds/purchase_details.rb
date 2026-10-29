if PurchaseDetail.none?
  ingredients = Ingredient.all.to_a

  Purchase.find_each do |purchase|
    subtotal = 0.0

    rand(2..6).times do
      ingredient = ingredients.sample
      measure = Measure.where(type: ingredient.base_measure.type).to_a.sample
      factor = measure.factor_base.to_f
      quantity = rand(1.0..20.0).round(3)
      unit_cost_purchase = rand(0.5..15.0).round(4)
      line_subtotal = (quantity * unit_cost_purchase).round(2)
      subtotal += line_subtotal

      PurchaseDetail.create!(
        purchase: purchase,
        ingredient: ingredient,
        quantity: quantity,
        measure: measure,
        base_quantity: (quantity * factor).round(6),
        unit_cost_purchase: unit_cost_purchase,
        unit_cost_base: (unit_cost_purchase / factor).round(6),
        line_subtotal: line_subtotal,
        batch: rand < 0.5 ? "LOTE-#{Faker::Number.number(digits: 5)}" : nil,
        expiration_date: ingredient.perishable ? purchase.date + rand(5..180).days : nil
      )
    end

    tax = (subtotal * 0.16).round(2)
    purchase.update!(
      subtotal: subtotal.round(2),
      tax: tax,
      total: (subtotal + tax).round(2)
    )
  end
end
