# db/migrate/20260101000014_create_orders.rb
class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders, id: :uuid do |t|
      t.references :customer, type: :uuid, foreign_key: true, null: true
      t.references :user, type: :uuid, null: false, foreign_key: true
      t.string :status, null: false, limit: 30, default: "open"
      t.datetime :opened_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.datetime :closed_at
      t.decimal :subtotal, precision: 14, scale: 2, null: false, default: 0
      t.decimal :tax, precision: 14, scale: 2, null: false, default: 0
      t.decimal :tip, precision: 14, scale: 2, null: false, default: 0
      t.decimal :total, precision: 14, scale: 2, null: false, default: 0
      t.text :notes

      t.timestamps
    end

    add_index :orders, :status
    add_index :orders, :opened_at
    add_check_constraint :orders,
      "status IN ('open', 'in_preparation', 'served', 'paid', 'closed', 'cancelled')",
      name: "orders_status_valid"
    add_check_constraint :orders, "subtotal >= 0 AND tax >= 0 AND tip >= 0 AND total >= 0",
      name: "orders_amounts_non_negative"
  end
end