# db/migrate/20260101000005_create_settings.rb
class CreateSettings < ActiveRecord::Migration[8.0]
  def change
    create_table :settings, id: :uuid do |t|
      t.string :key, null: false
      t.text :value
      t.text :description

      t.timestamps
    end

    add_index :settings, :key, unique: true
  end
end