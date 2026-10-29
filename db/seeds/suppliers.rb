if Supplier.none?
  40.times do |index|
    Supplier.create!(
      rif: "J-#{format('%08d', index + 1)}-#{rand(0..9)}",
      name: Faker::Company.name,
      phone: Faker::PhoneNumber.phone_number,
      phone_secondary: index.even? ? Faker::PhoneNumber.cell_phone : nil,
      location: Faker::Address.full_address,
      email: Faker::Internet.unique.email
    )
  end
end
