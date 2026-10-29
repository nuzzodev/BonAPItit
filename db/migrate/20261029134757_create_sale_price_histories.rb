# db/migrate/20260101000022_create_sale_price_histories.rb
class CreateSalePriceHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :sale_price_histories, id: :uuid do |t|
      t.references :dish, type: :uuid, foreign_key: true, null: true
      t.references :combo, type: :uuid, foreign_key: true, null: true
      t.decimal :previous_price, precision: 14, scale: 2
      t.decimal :new_price, precision: 14, scale: 2, null: false
      t.text :reason
      t.datetime :date, null: false
      t.references :changed_by, type: :uuid, foreign_key: { to_table: :users }, null: true

      t.timestamps
    end

    add_index :sale_price_histories, :date
    add_check_constraint :sale_price_histories,
      "((dish_id IS NOT NULL AND combo_id IS NULL) OR (dish_id IS NULL AND combo_id IS NOT NULL))",
      name: "sale_price_histories_dish_xor_combo"
    add_check_constraint :sale_price_histories, "new_price >= 0",
      name: "sale_price_histories_new_price_non_negative"
  end
end