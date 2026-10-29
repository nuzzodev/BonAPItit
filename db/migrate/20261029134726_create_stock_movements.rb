# db/migrate/20260101000020_create_stock_movements.rb
class CreateStockMovements < ActiveRecord::Migration[8.0]
  def change
    create_table :stock_movements, id: :uuid do |t|
      t.references :ingredient, type: :uuid, null: false, foreign_key: true
      t.string :type, null: false, limit: 40
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.references :measure, type: :uuid, null: false, foreign_key: true
      t.decimal :base_quantity, precision: 18, scale: 6, null: false
      t.decimal :unit_cost_base, precision: 18, scale: 6
      t.decimal :value, precision: 14, scale: 2
      t.string :reference_type, limit: 50
      t.uuid :reference_id
      t.datetime :date, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.references :created_by, type: :uuid, foreign_key: { to_table: :users }, null: true
      t.text :notes

      t.timestamps
    end

    add_index :stock_movements, [:ingredient_id, :date]
    add_index :stock_movements, [:reference_type, :reference_id]
    add_index :stock_movements, :type
    add_index :stock_movements, :date
    add_check_constraint :stock_movements,
      "type IN ('purchase', 'sale_consumption', 'waste', 'adjustment_positive', 'adjustment_negative', 'resale_entry', 'resale_exit')",
      name: "stock_movements_type_valid"
  end
end