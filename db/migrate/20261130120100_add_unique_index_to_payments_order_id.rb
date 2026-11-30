class AddUniqueIndexToPaymentsOrderId < ActiveRecord::Migration[8.1]
  def up
    remove_index :payments, :order_id
    add_index :payments, :order_id, unique: true
  end

  def down
    remove_index :payments, :order_id
    add_index :payments, :order_id
  end
end
