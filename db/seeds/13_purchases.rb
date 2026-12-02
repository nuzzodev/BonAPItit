# db/seeds/13_purchases.rb
require "bigdecimal"

# Las compras pueden incluir ingredientes o platillos de reventa.
# Los platillos de reventa (Dish#type == "resale") deben comprarse con `dish_name`,
# nunca con `ingredient_name`, y su medida debe ser de tipo "unit".
PURCHASES = [
  {
    supplier_rif: "J-12345678",
    date: 10.days.ago.to_date,
    invoice_number: "FAC-000001",
    payment_type_name: "Transferencia bancaria",
    details: [
      { ingredient_name: "Harina de maíz",  quantity: 20.0, measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 1.20 },
      { ingredient_name: "Aceite vegetal",  quantity: 15.0, measure_type: "volume", measure_name: "litro",     unit_cost_purchase: 2.00 },
      { ingredient_name: "Agua",            quantity: 20.0, measure_type: "volume", measure_name: "litro",     unit_cost_purchase: 0.10 },
      { ingredient_name: "Sal",             quantity: 5.0,  measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 0.50 },
      { ingredient_name: "Arroz",           quantity: 10.0, measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 1.10 },
      { ingredient_name: "Caraotas negras", quantity: 10.0, measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 2.20 },
      { ingredient_name: "Plátano",         quantity: 5.0,  measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 0.90 },
      { ingredient_name: "Tomate",          quantity: 5.0,  measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 1.30 },
      { ingredient_name: "Lechuga",         quantity: 3.0,  measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 1.50 },
      { ingredient_name: "Papa",            quantity: 10.0, measure_type: "mass",   measure_name: "kilogramo", unit_cost_purchase: 1.50 }
    ]
  },
  {
    supplier_rif: "J-23456789",
    date: 5.days.ago.to_date,
    invoice_number: "FAC-000002",
    payment_type_name: "Efectivo $",
    details: [
      { ingredient_name: "Carne de res", quantity: 15.0, measure_type: "mass", measure_name: "kilogramo", unit_cost_purchase: 8.50 },
      { ingredient_name: "Pollo",        quantity: 12.0, measure_type: "mass", measure_name: "kilogramo", unit_cost_purchase: 5.00 },
      { ingredient_name: "Cerdo",        quantity: 8.0,  measure_type: "mass", measure_name: "kilogramo", unit_cost_purchase: 6.00 }
    ]
  },
  {
    supplier_rif: "J-34567890",
    date: 4.days.ago.to_date,
    invoice_number: "FAC-000003",
    payment_type_name: "Transferencia bancaria",
    details: [
      { ingredient_name: "Queso blanco", quantity: 10.0, measure_type: "mass", measure_name: "kilogramo", unit_cost_purchase: 4.50 }
    ]
  },
  {
    supplier_rif: "J-45678901",
    date: 2.days.ago.to_date,
    invoice_number: "FAC-000004",
    payment_type_name: "Punto de venta",
    details: [
      { dish_name: "Refresco lata",    quantity: 48.0, measure_type: "unit", measure_name: "unidad", unit_cost_purchase: 0.80 },
      { dish_name: "Botella de agua",  quantity: 36.0, measure_type: "unit", measure_name: "unidad", unit_cost_purchase: 0.50 },
      { dish_name: "Café para llevar", quantity: 24.0, measure_type: "unit", measure_name: "unidad", unit_cost_purchase: 0.60 }
    ]
  },
  {
    supplier_rif: "J-56789012",
    date: 2.days.ago.to_date,
    invoice_number: "FAC-000005",
    payment_type_name: "Efectivo $",
    details: [
      { ingredient_name: "Pan de hamburguesa", quantity: 24.0, measure_type: "unit", measure_name: "unidad", unit_cost_purchase: 0.60 }
    ]
  }
]

PURCHASES.each do |attrs|
  supplier = Supplier.kept.find_by!(rif: attrs[:supplier_rif])
  next if Purchase.kept.where(supplier: supplier, invoice_number: attrs[:invoice_number]).exists?

  details = attrs[:details].map do |d|
    item = if d[:dish_name].present?
      { dish: Dish.kept.find_by!(name: d[:dish_name]) }
    else
      { ingredient: Ingredient.kept.find_by!(name: d[:ingredient_name]) }
    end

    item.merge(
      measure:            Measure.find_by!(type: d[:measure_type], name: d[:measure_name]),
      quantity:           d[:quantity],
      unit_cost_purchase: d[:unit_cost_purchase]
    )
  end

  payment_type = PaymentType.kept.find_by(name: attrs[:payment_type_name])

  Purchases::Create.call(
    supplier:       supplier,
    date:           attrs[:date],
    details:        details,
    invoice_number: attrs[:invoice_number],
    payment_type:   payment_type,
    tax:            0,
    notes:          "Compra sembrada por seeder",
    created_by:     Current.user
  )

  puts "    ✓ Compra #{attrs[:invoice_number]}"
end

puts "  ✓ Compras: #{Purchase.kept.count}"
