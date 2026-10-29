# db/migrate/20260101000021_create_ingredient_price_histories.rb
class CreateIngredientPriceHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :ingredient_price_histories, id: :uuid do |t|
      t.references :ingredient, type: :uuid, null: false, foreign_key: true
      t.decimal :base_price, precision: 18, scale: 6, null: false
      t.datetime :effective_date, null: false
      t.string :origin, null: false, limit: 30
      t.uuid :reference_id

      t.timestamps
    end

    add_index :ingredient_price_histories, [:ingredient_id, :effective_date]
    add_index :ingredient_price_histories, [:reference_id, :origin]
    add_check_constraint :ingredient_price_histories, "base_price >= 0",
      name: "ingredient_price_histories_base_price_non_negative"
    add_check_constraint :ingredient_price_histories,
      "origin IN ('purchase', 'manual_adjustment')",
      name: "ingredient_price_histories_origin_valid"
  end
end