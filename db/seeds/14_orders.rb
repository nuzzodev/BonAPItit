require "bigdecimal"

mesonero = User.kept.find_by!(email: "mesonero@bonapitit.local")
cajero   = User.kept.find_by!(email: "cajero@bonapitit.local")
cliente  = Customer.kept.first
efectivo = PaymentType.kept.find_by!(name: "Efectivo Bs")

def create_order_with_details(user:, customer:, details:)
  order = Order.create!(
    user:      user,
    customer:  customer,
    status:    "open",
    opened_at: Time.current,
    notes:     "Orden sembrada por seeder"
  )

  details.each do |d|
    if d[:dish_name].present?
      order.order_details.create!(
        dish:     Dish.kept.find_by!(name: d[:dish_name]),
        quantity: d[:quantity]
      )
    else
      order.order_details.create!(
        combo:    Combo.kept.find_by!(name: d[:combo_name]),
        quantity: d[:quantity]
      )
    end
  end

  order
end

def serve_order(order:, created_by:)
  order.order_details.each do |detail|
    OrderDetails::StartPreparation.call(order_detail: detail, created_by: created_by)
    OrderDetails::Serve.call(order_detail: detail, created_by: created_by)
  end
end

# Nota: la restricción orders_status_valid de la base de datos no incluye
# el estado "ready" (aunque Order::STATUSES sí). Por eso no se siembra una
# orden en "ready" y las órdenes servidas avanzan de in_preparation a served.
# El servicio OrderDetails::Ready sí se usa en la orden 2, pero sin llegar a
# que la orden completa cambie a "ready" (queda un detalle en preparación).

# Orden 1: open
if Order.where(status: "open").none?
  create_order_with_details(
    user:     mesonero,
    customer: cliente,
    details: [
      { dish_name: "Arepa con queso", quantity: 2 },
      { dish_name: "Refresco lata",   quantity: 2 }
    ]
  )
  puts "    ✓ Orden open"
end

# Orden 2: in_preparation (un detalle listo y otro en preparación)
if Order.where(status: "in_preparation").none?
  order = create_order_with_details(
    user:     mesonero,
    customer: cliente,
    details: [
      { dish_name: "Hamburguesa criolla", quantity: 1 },
      { dish_name: "Refresco lata",       quantity: 1 }
    ]
  )

  first, second = order.order_details.to_a
  OrderDetails::StartPreparation.call(order_detail: first,  created_by: Current.user)
  OrderDetails::StartPreparation.call(order_detail: second, created_by: Current.user)
  OrderDetails::Ready.call(order_detail: first, created_by: Current.user)

  puts "    ✓ Orden in_preparation"
end

# Orden 3: served
if Order.where(status: "served").none?
  order = create_order_with_details(
    user:     mesonero,
    customer: cliente,
    details: [
      { dish_name: "Tequeños (4 unidades)", quantity: 1 },
      { dish_name: "Botella de agua",       quantity: 1 }
    ]
  )
  serve_order(order: order, created_by: Current.user)
  puts "    ✓ Orden served"
end

# Orden 4: paid
if Order.where(status: "paid").none?
  order = create_order_with_details(
    user:     mesonero,
    customer: cliente,
    details: [
      { dish_name: "Empanada de queso", quantity: 2 },
      { dish_name: "Café para llevar",  quantity: 2 }
    ]
  )
  serve_order(order: order, created_by: Current.user)

  # Los totales se recalculan en la base de datos desde los callbacks de
  # OrderDetail; se recarga la orden para no usar un subtotal obsoleto.
  order.reload

  # Orders::Pay aplica el impuesto desde settings antes de validar el pago,
  # por lo que el monto debe calcularse con el mismo criterio.
  tax_rate = Setting.find_by(key: "tax_rate")&.value.to_d || 0.to_d
  amount   = order.subtotal.to_d + (order.subtotal.to_d * tax_rate).round(2)

  Orders::Pay.call(
    order:      order,
    details:    [ { payment_type_id: efectivo.id, amount: amount, reference: nil } ],
    tip:        0,
    created_by: cajero
  )
  puts "    ✓ Orden paid"
end

# Orden 5: cancelled
if Order.where(status: "cancelled").none?
  order = create_order_with_details(
    user:     mesonero,
    customer: cliente,
    details: [ { dish_name: "Arepa con queso", quantity: 1 } ]
  )
  Orders::Cancel.call(order: order, created_by: mesonero)
  puts "    ✓ Orden cancelled"
end

puts "  ✓ Órdenes: #{Order.count} (open: #{Order.where(status: 'open').count}, in_preparation: #{Order.where(status: 'in_preparation').count}, served: #{Order.where(status: 'served').count}, paid: #{Order.where(status: 'paid').count}, cancelled: #{Order.where(status: 'cancelled').count})"
