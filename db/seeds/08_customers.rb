CUSTOMERS = [
  { document_number: "V-12345678", full_name: "María González",      phone: "+58 414 123 4567", email: "maria@example.com" },
  { document_number: "V-23456789", full_name: "José Rodríguez",       phone: "+58 414 234 5678", email: "jose@example.com" },
  { document_number: "V-34567890", full_name: "Carmen Pérez",         phone: "+58 414 345 6789", email: "carmen@example.com" },
  { document_number: "V-45678901", full_name: "Luis Martínez",        phone: "+58 414 456 7890", email: "luis@example.com" },
  { document_number: "V-56789012", full_name: "Ana Silva",            phone: "+58 414 567 8901", email: "ana@example.com" },
  { document_number: "E-1234567",  full_name: "Pedro Ramírez",         phone: "+58 414 678 9012", email: "pedro@example.com" },
  { document_number: "E-2345678",  full_name: "Laura Torres",          phone: "+58 414 789 0123", email: "laura@example.com" },
  { document_number: "J-12345678", full_name: "Inversiones Delta C.A.",phone: "+58 212 555 0201", email: "contacto@delta.com" },
  { document_number: "J-23456789", full_name: "Grupo Oriente C.A.",    phone: "+58 212 555 0202", email: "contacto@oriente.com" },
  { document_number: "V-67890123", full_name: "Carlos Mendoza",        phone: "+58 414 890 1234", email: "carlos@example.com" }
]

CUSTOMERS.each do |attrs|
  Customer.kept.find_or_create_by!(document_number: attrs[:document_number]) do |customer|
    customer.full_name = attrs[:full_name]
    customer.phone     = attrs[:phone]
    customer.email     = attrs[:email]
  end
end

puts "  ✓ Clientes: #{Customer.count}"