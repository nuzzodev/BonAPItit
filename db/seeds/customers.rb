if Customer.none?
  120.times do |index|
    Customer.create!(
      document_number: index % 6 == 0 ? nil : "V-#{format('%07d', index + 1)}",
      full_name: Faker::Name.name,
      address: Faker::Address.full_address,
      phone: Faker::PhoneNumber.cell_phone,
      email: Faker::Internet.unique.email
    )
  end
end
