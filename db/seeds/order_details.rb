if OrderDetail.none?
  dishes = Dish.all.to_a
  combos = Combo.all.to_a
  detail_statuses = %w[pending pending in_preparation served cancelled]

  Order.find_each do |order|
    rand(1..5).times do
      item = rand < 0.7 ? dishes.sample : combos.sample
      quantity = rand(1..4)
      unit_price = item.sale_price.to_f
      unit_cost = if item.is_a?(Dish)
                    (item.cost || 0).to_f
      else
                    (item.total_cost || 0).to_f
      end

      OrderDetail.create!(
        order: order,
        dish: item.is_a?(Dish) ? item : nil,
        combo: item.is_a?(Combo) ? item : nil,
        quantity: quantity,
        unit_price: unit_price,
        unit_cost: unit_cost,
        subtotal: (unit_price * quantity).round(2),
        status: detail_statuses.sample,
        notes: rand < 0.1 ? Faker::Lorem.sentence : nil
      )
    end

    billable_details = order.order_details.where.not(status: "cancelled")
    subtotal = billable_details.sum { |detail| detail.subtotal.to_f }.round(2)
    tax = (subtotal * 0.16).round(2)
    tip = rand < 0.4 ? (subtotal * rand(0.05..0.15)).round(2) : 0

    order.update!(
      subtotal: subtotal,
      tax: tax,
      tip: tip,
      total: (subtotal + tax + tip).round(2)
    )
  end
end
