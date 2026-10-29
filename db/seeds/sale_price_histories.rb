if SalePriceHistory.none?
  dishes = Dish.all.to_a
  combos = Combo.all.to_a
  users = User.all.to_a
  history_count = 150

  history_count.times do
    item = rand < 0.7 ? dishes.sample : combos.sample
    current_price = item.sale_price.to_f
    previous_price = rand < 0.75 ? (current_price * rand(0.80..0.95)).round(2) : nil

    SalePriceHistory.create!(
      dish: item.is_a?(Dish) ? item : nil,
      combo: item.is_a?(Combo) ? item : nil,
      previous_price: previous_price,
      new_price: current_price.round(2),
      reason: Faker::Lorem.sentence,
      date: Faker::Time.between(from: 1.year.ago, to: Time.current),
      changed_by: users.sample
    )
  end
end
