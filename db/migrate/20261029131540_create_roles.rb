# db/migrate/20260101000004_create_roles.rb
class CreateRoles < ActiveRecord::Migration[8.0]
  def change
    create_table :roles, id: :uuid do |t|
      t.string :name, null: false
      t.text :description
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :roles, :name, unique: true, where: "discarded_at IS NULL"
    add_index :roles, :discarded_at
  end
end