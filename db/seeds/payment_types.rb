payment_type_names = [
  "Efectivo",
  "Tarjeta de débito",
  "Tarjeta de crédito",
  "Transferencia bancaria",
  "Pago móvil",
  "Punto de venta",
  "Zelle",
  "Efectivo divisa"
]

payment_type_names.each do |name|
  PaymentType.find_or_create_by!(name: name)
end
