if IngredientPriceHistory.none?
  purchases = Purchase.all.to_a

  Ingredient.find_each do |ingredient|
    rand(2..3).times do
      origin = IngredientPriceHistory::ORIGINS.sample

      IngredientPriceHistory.create!(
        ingredient: ingredient,
        base_price: rand(0.1..25.0).round(6),
        effective_date: Faker::Time.between(from: 1.year.ago, to: Time.current),
        origin: origin,
        reference_id: origin == "purchase" ? purchases.sample&.id : nil
      )
    end
  end
end
