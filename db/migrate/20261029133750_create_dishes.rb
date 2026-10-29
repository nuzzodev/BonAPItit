# db/migrate/20260101000010_create_dishes.rb
class CreateDishes < ActiveRecord::Migration[8.0]
  def change
    create_table :dishes, id: :uuid do |t|
      t.string :name, null: false
      t.string :category
      t.string :type, null: false, limit: 20
      t.decimal :sale_price, precision: 14, scale: 2, null: false
      t.decimal :cost, precision: 14, scale: 2
      t.decimal :profitability, precision: 10, scale: 4
      t.decimal :stock, precision: 12, scale: 3
      t.decimal :stock_min, precision: 12, scale: 3
      t.text :notes
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :dishes, :name, unique: true, where: "discarded_at IS NULL"
    add_index :dishes, :type
    add_index :dishes, :discarded_at
    add_check_constraint :dishes, "type IN ('recipe', 'resale')", name: "dishes_type_valid"
    add_check_constraint :dishes, "sale_price >= 0", name: "dishes_sale_price_non_negative"
    add_check_constraint :dishes,
      "(type = 'recipe' AND stock IS NULL AND stock_min IS NULL) OR (type = 'resale' AND stock IS NOT NULL)",
      name: "dishes_stock_only_for_resale"
  end
end