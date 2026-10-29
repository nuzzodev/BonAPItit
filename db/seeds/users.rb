if User.none?
  roles = Role.all.to_a
  admin_role = Role.find_by(name: "Administrador") || roles.first
  default_password = "Password123!"

  User.create!(
    name: "Administrador BonAPItit",
    username: "admin",
    email: "admin@bonapitit.test",
    password: default_password,
    password_confirmation: default_password,
    role: admin_role,
    confirmed_at: Time.current
  )

  39.times do |index|
    first_name = Faker::Name.first_name
    last_name = Faker::Name.last_name
    username = [ first_name, last_name, index + 2 ].map { |part| part.to_s.parameterize }.join(".")

    User.create!(
      name: "#{first_name} #{last_name}",
      username: username,
      email: Faker::Internet.unique.email(name: "#{first_name} #{last_name}"),
      password: default_password,
      password_confirmation: default_password,
      role: roles.sample,
      confirmed_at: Time.current
    )
  end
end
