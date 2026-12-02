# db/seeds/07_suppliers.rb
SUPPLIERS = [
  { rif: "J-12345678", name: "Distribuidora El Maizal",       phone: "04125550101", email: "ventas@elmaizal.com" },
  { rif: "J-23456789", name: "Frigorífico Los Llanos",         phone: "04125550102", email: "ventas@losllanos.com" },
  { rif: "J-34567890", name: "Lácteos La Esperanza",           phone: "04125550103", email: "ventas@laesperanza.com" },
  { rif: "J-45678901", name: "Bebidas y Más C.A.",             phone: "04125550104", email: "ventas@bebidasymas.com" },
  { rif: "J-56789012", name: "Panadería Industrial Caracas",   phone: "04125550105", email: "ventas@pic.com" }
]

SUPPLIERS.each do |attrs|
  Supplier.kept.find_or_create_by!(rif: attrs[:rif]) do |supplier|
    supplier.name  = attrs[:name]
    supplier.phone = attrs[:phone]
    supplier.email = attrs[:email]
  end
end

puts "  ✓ Proveedores: #{Supplier.count}"