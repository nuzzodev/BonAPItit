# db/migrate/20260101000015_create_order_details.rb
class CreateOrderDetails < ActiveRecord::Migration[8.0]
  def change
    create_table :order_details, id: :uuid do |t|
      t.references :order, type: :uuid, null: false, foreign_key: true
      t.references :dish, type: :uuid, foreign_key: true, null: true
      t.references :combo, type: :uuid, foreign_key: true, null: true
      t.integer :quantity, null: false
      t.decimal :unit_price, precision: 14, scale: 2, null: false
      t.decimal :unit_cost, precision: 14, scale: 2, null: false
      t.decimal :subtotal, precision: 14, scale: 2, null: false
      t.string :status, limit: 30, default: "pending"
      t.text :notes

      t.timestamps
    end

    add_index :order_details, :status
    add_check_constraint :order_details, "quantity > 0", name: "order_details_quantity_positive"
    add_check_constraint :order_details,
      "((dish_id IS NOT NULL AND combo_id IS NULL) OR (dish_id IS NULL AND combo_id IS NOT NULL))",
      name: "order_details_dish_xor_combo"
    add_check_constraint :order_details, "unit_price >= 0 AND unit_cost >= 0 AND subtotal >= 0",
      name: "order_details_amounts_non_negative"
  end
end