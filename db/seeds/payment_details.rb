if PaymentDetail.none?
  users = User.all.to_a
  payment_types = PaymentType.all.to_a

  Order.where(status: %w[paid closed]).find_each do |order|
    remaining = order.total.to_f
    next if remaining <= 0

    splits = remaining > 20 && rand < 0.4 ? 2 : 1

    splits.times do |index|
      amount = if splits == 2 && index.zero?
                 (remaining * rand(0.4..0.6)).round(2)
      else
                 remaining.round(2)
      end
      break if amount <= 0

      PaymentDetail.create!(
        payment_type: payment_types.sample,
        order: order,
        amount: amount,
        reference: Faker::Number.number(digits: 8),
        date: order.closed_at || order.opened_at,
        created_by: users.sample
      )

      remaining = (remaining - amount).round(2)
    end
  end
end
