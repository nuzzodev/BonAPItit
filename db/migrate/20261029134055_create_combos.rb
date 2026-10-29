# db/migrate/20260101000011_create_combos.rb
class CreateCombos < ActiveRecord::Migration[8.0]
  def change
    create_table :combos, id: :uuid do |t|
      t.string :name, null: false
      t.decimal :sale_price, precision: 14, scale: 2, null: false
      t.decimal :total_cost, precision: 14, scale: 2
      t.text :notes
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :combos, :name, unique: true, where: "discarded_at IS NULL"
    add_index :combos, :discarded_at
    add_check_constraint :combos, "sale_price >= 0", name: "combos_sale_price_non_negative"
  end
end