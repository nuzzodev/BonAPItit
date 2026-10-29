# db/migrate/20260101000017_create_purchases.rb
class CreatePurchases < ActiveRecord::Migration[8.0]
  def change
    create_table :purchases, id: :uuid do |t|
      t.string :invoice_number
      t.date :date, null: false
      t.references :supplier, type: :uuid, null: false, foreign_key: true
      t.string :status, null: false, limit: 30, default: "draft"
      t.datetime :received_at
      t.decimal :subtotal, precision: 14, scale: 2
      t.decimal :tax, precision: 14, scale: 2
      t.decimal :total, precision: 14, scale: 2
      t.references :payment_type, type: :uuid, foreign_key: true, null: true
      t.text :notes
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :purchases, :invoice_number
    add_index :purchases, :date
    add_index :purchases, :status
    add_index :purchases, :discarded_at
    add_index :purchases, [:supplier_id, :invoice_number], unique: true,
              where: "invoice_number IS NOT NULL AND discarded_at IS NULL",
              name: "purchases_supplier_invoice_unique"
    add_check_constraint :purchases,
      "status IN ('draft', 'received', 'cancelled')",
      name: "purchases_status_valid"
  end
end