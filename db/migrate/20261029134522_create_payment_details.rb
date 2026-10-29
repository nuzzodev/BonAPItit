# db/migrate/20260101000016_create_payment_details.rb
class CreatePaymentDetails < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_details, id: :uuid do |t|
      t.references :payment_type, type: :uuid, null: false, foreign_key: true
      t.references :order, type: :uuid, null: false, foreign_key: true
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :reference
      t.datetime :date, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.references :created_by, type: :uuid, foreign_key: { to_table: :users }, null: true

      t.timestamps
    end

    add_index :payment_details, :date
    add_check_constraint :payment_details, "amount > 0", name: "payment_details_amount_positive"
  end
end