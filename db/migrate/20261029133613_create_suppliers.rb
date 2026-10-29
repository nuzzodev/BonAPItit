# db/migrate/20260101000007_create_suppliers.rb
class CreateSuppliers < ActiveRecord::Migration[8.0]
  def change
    create_table :suppliers, id: :uuid do |t|
      t.string :rif, null: false
      t.string :name, null: false
      t.string :phone
      t.string :phone_secondary
      t.text :location
      t.string :email
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :suppliers, :rif, unique: true, where: "discarded_at IS NULL"
    add_index :suppliers, :discarded_at
  end
end