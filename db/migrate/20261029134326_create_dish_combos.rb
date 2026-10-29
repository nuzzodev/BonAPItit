# db/migrate/20260101000012_create_dish_combos.rb
class CreateDishCombos < ActiveRecord::Migration[8.0]
  def change
    create_table :dish_combos, id: :uuid do |t|
      t.references :dish, type: :uuid, null: false, foreign_key: true
      t.references :combo, type: :uuid, null: false, foreign_key: true
      t.integer :quantity, null: false, default: 1

      t.timestamps
    end

    add_index :dish_combos, [:dish_id, :combo_id], unique: true
    add_check_constraint :dish_combos, "quantity > 0", name: "dish_combos_quantity_positive"
  end
end