if Purchase.none?
  suppliers = Supplier.all.to_a
  payment_types = PaymentType.all.to_a
  statuses = %w[received received received draft draft cancelled]
  purchase_count = 120

  purchase_count.times do |index|
    status = statuses.sample
    purchase_date = Faker::Date.between(from: 1.year.ago.to_date, to: Date.current)

    Purchase.create!(
      invoice_number: "FAC-#{format('%06d', index + 1)}",
      date: purchase_date,
      supplier: suppliers.sample,
      status: status,
      received_at: status == "received" ? purchase_date.to_time + 1.day : nil,
      payment_type: status == "cancelled" ? nil : payment_types.sample,
      notes: rand < 0.2 ? Faker::Lorem.sentence : nil
    )
  end
end
