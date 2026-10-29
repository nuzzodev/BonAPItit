role_rows = [
  { name: "Administrador", description: "Acceso total al sistema y a la configuración." },
  { name: "Gerente", description: "Supervisión de operaciones, compras y reportes." },
  { name: "Cajero", description: "Gestión de órdenes, cobros y cierres de caja." },
  { name: "Cocinero", description: "Preparación de platillos y control de insumos." },
  { name: "Almacenista", description: "Control de inventario, compras y mermas." },
  { name: "Mesonero", description: "Atención de mesas y toma de pedidos." }
]

role_rows.each do |attributes|
  Role.find_or_create_by!(name: attributes[:name]) do |role|
    role.description = attributes[:description]
  end
end
