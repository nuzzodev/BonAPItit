# db/migrate/20260101000003_create_payment_types.rb
class CreatePaymentTypes < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_types, id: :uuid do |t|
      t.string :name, null: false
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :payment_types, :name, unique: true, where: "discarded_at IS NULL"
    add_index :payment_types, :discarded_at
  end
end