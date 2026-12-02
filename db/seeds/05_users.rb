# db/seeds/05_users.rb
USERS = [
  { email: "admin@bonapitit.local",    password: "password123", name: "Administrador",   username: "admin",    role: "Administrador" },
  { email: "gerente@bonapitit.local",  password: "password123", name: "Gerente Demo",    username: "gerente",  role: "Gerente" },
  { email: "cajero@bonapitit.local",   password: "password123", name: "Cajero Demo",     username: "cajero",   role: "Cajero" },
  { email: "cocinero@bonapitit.local", password: "password123", name: "Cocinero Demo",   username: "cocinero", role: "Cocinero" },
  { email: "mesonero@bonapitit.local", password: "password123", name: "Mesonero Demo",   username: "mesonero", role: "Mesonero" }
]

USERS.each do |attrs|
  user = User.find_or_initialize_by(email: attrs[:email])
  next if user.persisted?

  user.password              = attrs[:password]
  user.password_confirmation = attrs[:password]
  user.name                  = attrs[:name]
  user.username              = attrs[:username]
  user.role                  = Role.kept.find_by!(name: attrs[:role])
  user.skip_confirmation! if user.respond_to?(:skip_confirmation!)
  user.save!
end

puts "  ✓ Usuarios: #{User.count}"