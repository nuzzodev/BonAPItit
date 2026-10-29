# db/migrate/20260101000002_create_measures.rb
class CreateMeasures < ActiveRecord::Migration[8.0]
  def change
    create_table :measures, id: :uuid do |t|
      t.string :name, null: false
      t.string :abbreviation, null: false, limit: 20
      t.string :type, null: false, limit: 50
      t.decimal :factor_base, null: false, precision: 18, scale: 6
      t.boolean :is_base, default: false, null: false

      t.timestamps
    end

    add_index :measures, [:type, :name], unique: true
    add_index :measures, :type, unique: true, where: "is_base = true",
              name: "index_measures_on_one_base_per_type"
  end
end