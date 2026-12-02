# db/seeds.rb
# BonAPItit — Seeder
#
# Modos (variable SEED_MODE):
#   minimal (default) → roles, medidas, tipos de pago, settings, usuarios
#   demo              → minimal + catálogo (ingredientes, platos, combos, proveedores, clientes)
#   full              → demo + transaccional (compras, órdenes, mermas, ajustes, precios)
#
# Reset (variable SEED_RESET=1):
#   Borra todos los datos en orden de dependencias antes de sembrar.
#
# Uso:
#   rails db:seed                          # minimal
#   SEED_MODE=demo rails db:seed           # demo
#   SEED_MODE=full SEED_RESET=1 rails db:seed  # full con reset

# Audited serializa audited_changes en YAML. Rails 8.1 usa safe_dump por defecto
# y los modelos auditados manejan BigDecimal y fechas; se habilitan para el seeder.
require "bigdecimal"
ActiveRecord.yaml_column_permitted_classes |= [ BigDecimal, Date, Time, ActiveSupport::TimeWithZone ]

# Los datos de ejemplo no deben generar registros de auditoría.
# Además, audited 5.8.0 no es compatible con Rails 8.1 al auditar Dish
# (audited associated_with: :combos), por lo que se desactiva durante el seeder.
Audited.auditing_enabled = false

MODE  = ENV.fetch("SEED_MODE", "full")
RESET = ENV["SEED_RESET"] == "1"

unless %w[minimal demo full].include?(MODE)
  abort "SEED_MODE inválido: #{MODE}. Valores permitidos: minimal, demo, full."
end

puts "=" * 60
puts "BonAPItit — Seeder"
puts "Modo:  #{MODE}"
puts "Reset: #{RESET ? 'sí' : 'no'}"
puts "=" * 60

# Fase 0: reset
load Rails.root.join("db/seeds/00_reset.rb") if RESET

# Fase 1: base (siempre)
%w[01_roles 02_measures 03_payment_types 04_settings 05_users].each do |file|
  puts "\n→ #{file}"
  load Rails.root.join("db/seeds/#{file}.rb")
end

# Fase 2: catálogo (demo y full)
if %w[demo full].include?(MODE)
  %w[
    06_ingredients
    07_suppliers
    08_customers
    09_dishes
    10_dish_ingredients
    11_combos
    12_dish_combos
  ].each do |file|
    puts "\n→ #{file}"
    load Rails.root.join("db/seeds/#{file}.rb")
  end
end

# Fase 3: transaccional (solo full)
if MODE == "full"
  admin = User.kept.find_by!(email: "admin@bonapitit.local")
  Current.user = admin

  %w[
    13_purchases
    14_orders
    15_wastes
    16_adjustments
    17_sale_price_histories
  ].each do |file|
    puts "\n→ #{file}"
    load Rails.root.join("db/seeds/#{file}.rb")
  end

  Current.reset
end

puts "\n" + "=" * 60
puts "Seed completado."
puts "=" * 60

puts "\nResumen:"
{
  "Roles"              => Role.count,
  "Medidas"            => Measure.count,
  "Tipos de pago"      => PaymentType.count,
  "Settings"           => Setting.count,
  "Usuarios"           => User.count,
  "Ingredientes"       => Ingredient.count,
  "Proveedores"        => Supplier.count,
  "Clientes"           => Customer.count,
  "Platos"             => Dish.count,
  "Combos"             => Combo.count,
  "Compras"            => Purchase.count,
  "Órdenes"            => Order.count,
  "Pagos"              => Payment.count,
  "Mermas"             => Waste.count,
  "Movimientos stock"  => StockMovement.count,
  "Historial precios"  => IngredientPriceHistory.count,
  "Historial venta"    => SalePriceHistory.count
}.each { |label, count| puts "  #{label.ljust(22)}: #{count}" }

Audited.auditing_enabled = true
