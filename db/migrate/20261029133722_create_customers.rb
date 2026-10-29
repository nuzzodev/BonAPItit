# db/migrate/20260101000008_create_customers.rb
class CreateCustomers < ActiveRecord::Migration[8.0]
  def change
    create_table :customers, id: :uuid do |t|
      t.string :document_number
      t.string :full_name, null: false
      t.text :address
      t.string :phone
      t.string :email
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :customers, :document_number, unique: true, where: "document_number IS NOT NULL AND discarded_at IS NULL"
    add_index :customers, :discarded_at
  end
end