if Order.none?
  customers = Customer.all.to_a
  users = User.all.to_a
  statuses = %w[open open in_preparation served paid paid closed cancelled]
  order_count = 400

  order_count.times do
    status = statuses.sample
    opened_at = Faker::Time.between(from: 90.days.ago, to: Time.current)
    closed_at = if %w[paid closed cancelled].include?(status)
                  opened_at + rand(20..120).minutes
    end

    Order.create!(
      customer: rand < 0.75 ? customers.sample : nil,
      user: users.sample,
      status: status,
      opened_at: opened_at,
      closed_at: closed_at,
      subtotal: 0,
      tax: 0,
      tip: 0,
      total: 0,
      notes: rand < 0.15 ? Faker::Lorem.sentence : nil
    )
  end
end
