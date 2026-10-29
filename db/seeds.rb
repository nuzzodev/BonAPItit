require "faker"

Faker::Config.locale = "es"
Faker::Config.random = Random.new(20_261_029)
srand(20_261_029)

seeders = %w[
  measures
  payment_types
  roles
  settings
  users
  suppliers
  customers
  ingredients
  dishes
  combos
  dish_ingredients
  dish_combos
  purchases
  purchase_details
  orders
  order_details
  payment_details
  wastes
  stock_movements
  ingredient_price_histories
  sale_price_histories
]

ActiveRecord::Base.transaction do
  seeders.each do |seeder|
    puts "Sembrando #{seeder}..."
    load Rails.root.join("db/seeds", "#{seeder}.rb")
  end
end

puts "Seed completado."
