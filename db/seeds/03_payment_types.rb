# db/seeds/03_payment_types.rb
PAYMENT_TYPES = [
  "Efectivo $",
  "Efectivo USD",
  "Tarjeta de débito",
  "Tarjeta de crédito",
  "Pago móvil",
  "Transferencia bancaria",
  "Punto de venta",
  "Zelle"
]

PAYMENT_TYPES.each do |name|
  PaymentType.kept.find_or_create_by!(name: name)
end

puts "  ✓ Tipos de pago: #{PaymentType.count}"
