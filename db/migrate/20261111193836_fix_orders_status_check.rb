# db/migrate/XXXXXX_fix_orders_status_check.rb
class FixOrdersStatusCheck < ActiveRecord::Migration[8.1]
  def up
    remove_check_constraint :orders, name: "orders_status_valid"
    add_check_constraint :orders,
      "status IN ('open', 'in_preparation', 'ready', 'served', 'paid', 'cancelled')",
      name: "orders_status_valid"
  end

  def down
    remove_check_constraint :orders, name: "orders_status_valid"
    add_check_constraint :orders,
      "status IN ('open', 'in_preparation', 'served', 'paid', 'closed', 'cancelled')",
      name: "orders_status_valid"
  end
end