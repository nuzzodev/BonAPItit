# db/migrate/20260101000013_create_dish_ingredients.rb
class CreateDishIngredients < ActiveRecord::Migration[8.0]
  def change
    create_table :dish_ingredients, id: :uuid do |t|
      t.references :dish, type: :uuid, null: false, foreign_key: true
      t.references :ingredient, type: :uuid, null: false, foreign_key: true
      t.decimal :usable_quantity, precision: 12, scale: 3, null: false
      t.references :measure, type: :uuid, null: false, foreign_key: true
      t.decimal :yield_pct, precision: 5, scale: 4, null: false, default: 1.0

      t.timestamps
    end

    add_index :dish_ingredients, [:dish_id, :ingredient_id], unique: true
    add_check_constraint :dish_ingredients, "usable_quantity > 0", name: "dish_ingredients_usable_quantity_positive"
    add_check_constraint :dish_ingredients, "yield_pct > 0 AND yield_pct <= 1.0", name: "dish_ingredients_yield_pct_valid"
  end
end