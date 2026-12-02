# db/seeds/01_roles.rb
ROLES = [
  { name: "Administrador", description: "Acceso total al sistema y a la configuración." },
  { name: "Gerente",       description: "Supervisión de operaciones, compras y reportes." },
  { name: "Cajero",        description: "Gestión de órdenes, cobros y cierres de caja." },
  { name: "Cocinero",      description: "Preparación de platillos en el KDS." },
  { name: "Mesonero",      description: "Atención de mesas y toma de pedidos." }
]

ROLES.each do |attrs|
  Role.kept.find_or_create_by!(name: attrs[:name]) do |role|
    role.description = attrs[:description]
  end
end

puts "  ✓ Roles: #{Role.count}"