# app/services/demo/seed.rb
# Siembra NO destructiva del entorno demo.
#
# - Usa find_or_create_by / "existe?" para no borrar ni sobrescribir datos previos.
# - Los catálogos usan nombres "demo" para no chocar con datos reales existentes.
# - Las cuentas demo son @bonapitit.local y se alinean siempre a las credenciales
#   publicadas en la pantalla de inicio de sesión.
class Demo::Seed < ApplicationService
  ROLES = {
    "Administrador" => "Acceso total al sistema y a la configuración.",
    "Gerente"       => "Supervisión de operaciones, compras y reportes.",
    "Cajero"        => "Gestión de órdenes, cobros y cierres de caja.",
    "Cocinero"      => "Preparación de platillos en el KDS.",
    "Mesonero"      => "Atención de mesas y toma de pedidos."
  }.freeze

  MEASURES = [
    { type: "mass",   name: "gramo",     abbreviation: "g",   factor_base: 1.0,    is_base: true },
    { type: "mass",   name: "kilogramo", abbreviation: "kg",  factor_base: 1000.0, is_base: false },
    { type: "volume", name: "mililitro", abbreviation: "ml",  factor_base: 1.0,    is_base: true },
    { type: "volume", name: "litro",     abbreviation: "L",   factor_base: 1000.0, is_base: false },
    { type: "unit",   name: "unidad",    abbreviation: "u",   factor_base: 1.0,    is_base: true }
  ].freeze

  PAYMENT_TYPES = [ "Efectivo $", "Punto de venta", "Transferencia bancaria", "Zelle" ].freeze

  SETTINGS = [
    { key: "restaurant_name", value: "BonAPItit", description: "Nombre del restaurante." },
    { key: "theme",           value: "oliva",     description: "Tema visual activo." },
    { key: "tax_rate",        value: "0.16",      description: "Tasa de impuesto como fracción (0.16 = 16%)." }
  ].freeze

  INGREDIENTS = [
    { name: "Harina demo",  category: "Secos",    base: %w[mass gramo],       perishable: false },
    { name: "Queso demo",   category: "Lácteos",  base: %w[mass gramo],       perishable: true, shelf_life_days: 7 },
    { name: "Carne demo",   category: "Carnes",   base: %w[mass gramo],       perishable: true, shelf_life_days: 3 },
    { name: "Tomate demo",  category: "Verduras", base: %w[mass gramo],       perishable: true, shelf_life_days: 5 },
    { name: "Aceite demo",  category: "Secos",    base: %w[volume mililitro], perishable: false },
    { name: "Agua demo",    category: "Bebidas",  base: %w[volume mililitro], perishable: false },
    { name: "Papa demo",    category: "Verduras", base: %w[mass gramo],       perishable: true, shelf_life_days: 20 }
  ].freeze

  SUPPLIER = {
    rif: "J-90000001", name: "Proveedor Demo C.A.",
    phone: "0414-5550101", email: "proveedor@demo.local"
  }.freeze

  CUSTOMERS = [
    { document_number: "V-91000001", full_name: "Cliente Demo Uno", phone: "0414-5550201", email: "cliente1@demo.local" },
    { document_number: "V-91000002", full_name: "Cliente Demo Dos", phone: "0414-5550202", email: "cliente2@demo.local" }
  ].freeze

  RECIPE_DISHES = {
    "Arepa demo"       => { category: "Entradas",      sale_price: 3.50 },
    "Hamburguesa demo" => { category: "Platos fuertes", sale_price: 7.00 }
  }.freeze

  RESALE_DISHES = {
    "Refresco demo" => { category: "Bebidas", sale_price: 1.50, stock: 0, stock_min: 12 },
    "Cerveza demo"  => { category: "Bebidas", sale_price: 3.00, stock: 0, stock_min: 6 }
  }.freeze

  RECIPES = {
    "Arepa demo" => [
      { ingredient: "Harina demo", measure: %w[mass kilogramo],   quantity: 0.100, yield_pct: 1.0 },
      { ingredient: "Queso demo",  measure: %w[mass kilogramo],   quantity: 0.050, yield_pct: 0.95 },
      { ingredient: "Agua demo",   measure: %w[volume litro],     quantity: 0.120, yield_pct: 1.0 }
    ],
    "Hamburguesa demo" => [
      { ingredient: "Carne demo",  measure: %w[mass kilogramo],   quantity: 0.150, yield_pct: 0.90 },
      { ingredient: "Queso demo",  measure: %w[mass kilogramo],   quantity: 0.030, yield_pct: 0.95 },
      { ingredient: "Tomate demo", measure: %w[mass kilogramo],   quantity: 0.020, yield_pct: 0.95 }
    ]
  }.freeze

  BASE_PURCHASE_INVOICE = "DEMO-COMPRA-BASE".freeze
  ANNULLABLE_PURCHASE_INVOICE = "DEMO-COMPRA-ANULABLE".freeze

  ORDER_NOTES = {
    open:   "DEMO_PEDIDO_ABIERTO",
    served: "DEMO_PEDIDO_SERVIDO",
    paid:   "DEMO_PEDIDO_PAGADO"
  }.freeze

  def call
    previous_auditing = Audited.auditing_enabled
    Audited.auditing_enabled = false

    ActiveRecord::Base.transaction do
      Demo.lock!

      seed_base
      seed_users

      admin = users_by_role.fetch("Administrador")
      Current.user = admin

      seed_catalog
      seed_purchases(admin)
      seed_orders
      stamp_metadata
    end
  ensure
    Current.user = nil
    Audited.auditing_enabled = previous_auditing
  end

  private

  def seed_base
    ROLES.each do |name, description|
      Role.kept.find_or_create_by!(name: name) { |role| role.description = description }
    end

    MEASURES.each do |attrs|
      Measure.find_or_create_by!(type: attrs[:type], name: attrs[:name]) do |measure|
        measure.abbreviation = attrs[:abbreviation]
        measure.factor_base  = attrs[:factor_base]
        measure.is_base      = attrs[:is_base]
      end
    end

    PAYMENT_TYPES.each { |name| PaymentType.kept.find_or_create_by!(name: name) }

    SETTINGS.each do |attrs|
      Setting.find_or_create_by!(key: attrs[:key]) do |setting|
        setting.value       = attrs[:value]
        setting.description = attrs[:description]
      end
    end
  end

  def seed_users
    Demo::ACCOUNTS.each do |account|
      role = Role.kept.find_or_create_by!(name: account[:role]) do |r|
        r.description = ROLES.fetch(account[:role])
      end

      user = User.find_or_initialize_by(email: account[:email])
      user.assign_attributes(
        name: account[:name],
        username: account[:username],
        role: role,
        password: Demo::PASSWORD,
        password_confirmation: Demo::PASSWORD,
        discarded_at: nil,
        failed_attempts: 0,
        locked_at: nil,
        unlock_token: nil
      )
      user.save!
    end
  end

  def users_by_role
    Demo::ACCOUNTS.to_h do |account|
      [ account[:role], User.kept.find_by!(email: account[:email]) ]
    end
  end

  def seed_catalog
    supplier = Supplier.kept.find_or_create_by!(rif: SUPPLIER[:rif]) do |s|
      s.name  = SUPPLIER[:name]
      s.phone = SUPPLIER[:phone]
      s.email = SUPPLIER[:email]
    end

    CUSTOMERS.each do |attrs|
      Customer.kept.find_or_create_by!(document_number: attrs[:document_number]) do |customer|
        customer.full_name = attrs[:full_name]
        customer.phone     = attrs[:phone]
        customer.email     = attrs[:email]
      end
    end

    INGREDIENTS.each do |attrs|
      base_measure = Measure.find_by!(type: attrs[:base].first, name: attrs[:base].last)
      Ingredient.kept.find_or_create_by!(name: attrs[:name]) do |ingredient|
        ingredient.base_measure    = base_measure
        ingredient.category        = attrs[:category]
        ingredient.perishable      = attrs[:perishable]
        ingredient.shelf_life_days = attrs[:shelf_life_days]
        ingredient.stock           = 0
      end
    end

    RECIPE_DISHES.each do |name, attrs|
      Dish.kept.find_or_create_by!(name: name) do |dish|
        dish.type       = "recipe"
        dish.category   = attrs[:category]
        dish.sale_price = attrs[:sale_price]
        dish.cost       = 0
      end
    end

    RESALE_DISHES.each do |name, attrs|
      Dish.kept.find_or_create_by!(name: name) do |dish|
        dish.type       = "resale"
        dish.category   = attrs[:category]
        dish.sale_price = attrs[:sale_price]
        dish.cost       = 0
        dish.stock      = attrs[:stock]
        dish.stock_min  = attrs[:stock_min]
      end
    end

    seed_recipes
    seed_combo
    seed_retired_dish
  end

  def seed_recipes
    RECIPES.each do |dish_name, items|
      dish = Dish.kept.find_by!(name: dish_name)

      items.each do |attrs|
        ingredient = Ingredient.kept.find_by!(name: attrs[:ingredient])
        measure    = Measure.find_by!(type: attrs[:measure].first, name: attrs[:measure].last)

        dish_ingredient = dish.dish_ingredients.find_or_initialize_by(ingredient: ingredient)
        next if dish_ingredient.persisted?

        dish_ingredient.measure         = measure
        dish_ingredient.usable_quantity = attrs[:quantity]
        dish_ingredient.yield_pct       = attrs[:yield_pct]
        dish_ingredient.save!
      end
    end
  end

  def seed_combo
    combo = Combo.kept.find_or_create_by!(name: "Combo demo") do |c|
      c.sale_price = 4.50
    end

    { "Arepa demo" => 1, "Refresco demo" => 1 }.each do |dish_name, quantity|
      dish = Dish.kept.find_by!(name: dish_name)
      item = combo.dish_combos.find_or_initialize_by(dish: dish)
      item.quantity = quantity
      item.save!
    end
  end

  # Un platillo descartado de fábrica para demostrar la restauración desde la UI.
  def seed_retired_dish
    dish = Dish.with_discarded.find_or_initialize_by(name: "Plato retirado demo")
    if dish.new_record?
      dish.assign_attributes(
        type: "resale", category: "Demo", sale_price: 2.00,
        cost: 0, stock: 0, stock_min: 0
      )
      dish.save!
    end
    dish.discard unless dish.discarded?
  end

  def seed_purchases(admin)
    supplier = Supplier.kept.find_by!(rif: SUPPLIER[:rif])
    efectivo = PaymentType.kept.find_by!(name: "Efectivo $")

    seed_base_purchase(admin, supplier, efectivo)
    seed_annullable_purchase(admin, supplier, efectivo)
  end

  def seed_base_purchase(admin, supplier, payment_type)
    return if Purchase.with_discarded.exists?(invoice_number: BASE_PURCHASE_INVOICE)

    purchase = Purchases::Create.call(
      supplier: supplier,
      date: 2.days.ago.to_date,
      invoice_number: BASE_PURCHASE_INVOICE,
      payment_type: payment_type,
      tax: 0,
      notes: "Compra demo base: alimenta el catálogo y las órdenes de ejemplo.",
      created_by: admin,
      details: [
        { ingredient: Ingredient.kept.find_by!(name: "Harina demo"), measure: measure_for("mass", "kilogramo"), quantity: 10.0, unit_cost_purchase: 1.20 },
        { ingredient: Ingredient.kept.find_by!(name: "Queso demo"),  measure: measure_for("mass", "kilogramo"), quantity: 5.0,  unit_cost_purchase: 2.50 },
        { ingredient: Ingredient.kept.find_by!(name: "Carne demo"),  measure: measure_for("mass", "kilogramo"), quantity: 8.0,  unit_cost_purchase: 8.50 },
        { ingredient: Ingredient.kept.find_by!(name: "Tomate demo"), measure: measure_for("mass", "kilogramo"), quantity: 3.0,  unit_cost_purchase: 1.30 },
        { ingredient: Ingredient.kept.find_by!(name: "Aceite demo"), measure: measure_for("volume", "litro"),   quantity: 5.0,  unit_cost_purchase: 2.00 },
        { ingredient: Ingredient.kept.find_by!(name: "Agua demo"),   measure: measure_for("volume", "litro"),   quantity: 10.0, unit_cost_purchase: 0.10 },
        { dish: Dish.kept.find_by!(name: "Refresco demo"), measure: measure_for("unit", "unidad"), quantity: 24.0, unit_cost_purchase: 0.60 }
      ]
    )

    # La compra base queda fuera de la ventana de anulación (1 día) para que la
    # única factura anulable de la demo sea la dedicada.
    backdated = 2.days.ago
    purchase.update_columns(created_at: backdated, updated_at: backdated)
    purchase.purchase_details.update_all(created_at: backdated, updated_at: backdated)
  end

  def seed_annullable_purchase(admin, supplier, payment_type)
    return if Purchase.with_discarded.exists?(invoice_number: ANNULLABLE_PURCHASE_INVOICE)

    # Solo usa Papa demo y Cerveza demo, que ninguna orden consume: así la
    # anulación revierte stock sin chocar con consumos posteriores.
    Purchases::Create.call(
      supplier: supplier,
      date: Date.current,
      invoice_number: ANNULLABLE_PURCHASE_INVOICE,
      payment_type: payment_type,
      tax: 0,
      notes: "Compra demo recién cargada: pruébala desde el detalle de la compra con «Anular compra».",
      created_by: admin,
      details: [
        { ingredient: Ingredient.kept.find_by!(name: "Papa demo"), measure: measure_for("mass", "kilogramo"), quantity: 5.0, unit_cost_purchase: 1.50 },
        { dish: Dish.kept.find_by!(name: "Cerveza demo"), measure: measure_for("unit", "unidad"), quantity: 12.0, unit_cost_purchase: 1.10 }
      ]
    )
  end

  def seed_orders
    mesonero = users_by_role.fetch("Mesonero")
    cajero   = users_by_role.fetch("Cajero")
    customer = Customer.kept.find_by!(document_number: CUSTOMERS.first[:document_number])
    efectivo = PaymentType.kept.find_by!(name: "Efectivo $")

    unless Order.exists?(notes: ORDER_NOTES[:open])
      Orders::Create.call(
        user: mesonero,
        order_params: { customer_id: customer.id, notes: ORDER_NOTES[:open] },
        details_params: [
          { dish_id: Dish.kept.find_by!(name: "Arepa demo").id, quantity: 2 },
          { dish_id: Dish.kept.find_by!(name: "Refresco demo").id, quantity: 1 }
        ]
      )
    end

    unless Order.exists?(notes: ORDER_NOTES[:served])
      order = Orders::Create.call(
        user: mesonero,
        order_params: { customer_id: customer.id, notes: ORDER_NOTES[:served] },
        details_params: [
          { dish_id: Dish.kept.find_by!(name: "Hamburguesa demo").id, quantity: 1 },
          { dish_id: Dish.kept.find_by!(name: "Refresco demo").id, quantity: 1 }
        ]
      )
      prepare_and_serve(order, cajero)
    end

    unless Order.exists?(notes: ORDER_NOTES[:paid])
      order = Orders::Create.call(
        user: mesonero,
        order_params: { customer_id: customer.id, notes: ORDER_NOTES[:paid] },
        details_params: [
          { dish_id: Dish.kept.find_by!(name: "Arepa demo").id, quantity: 2 }
        ]
      )
      prepare_and_serve(order, cajero)
      order.reload
      Orders::Pay.call(
        order: order,
        details: [ { payment_type_id: efectivo.id, amount: order.total, reference: nil } ],
        created_by: cajero
      )
    end
  end

  def prepare_and_serve(order, created_by)
    order.order_details.reload.each do |detail|
      OrderDetails::StartPreparation.call(order_detail: detail, created_by: created_by)
      OrderDetails::Serve.call(order_detail: detail, created_by: created_by)
    end
  end

  def stamp_metadata
    now = Time.current.iso8601
    Setting.find_or_create_by!(key: Demo::INITIALIZED_KEY) do |setting|
      setting.value = now
      setting.description = "Marca de inicialización del modo demo."
    end
    Setting.find_or_create_by!(key: Demo::LAST_CLEANUP_KEY) do |setting|
      setting.value = now
      setting.description = "Última limpieza automática del modo demo."
    end
  end

  def measure_for(type, name)
    Measure.find_by!(type: type, name: name)
  end
end
