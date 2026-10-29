# db/migrate/20260101000009_create_ingredients.rb
class CreateIngredients < ActiveRecord::Migration[8.0]
  def change
    create_table :ingredients, id: :uuid do |t|
      t.string :name, null: false
      t.decimal :stock, precision: 12, scale: 3, default: 0, null: false
      t.string :category
      t.references :base_measure, type: :uuid, null: false, foreign_key: { to_table: :measures }
      t.decimal :stock_min, precision: 12, scale: 3
      t.boolean :perishable, default: false, null: false
      t.integer :shelf_life_days
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :ingredients, :name, unique: true, where: "discarded_at IS NULL"
    add_index :ingredients, :discarded_at
    add_check_constraint :ingredients, "stock >= 0", name: "ingredients_stock_non_negative"
  end
end