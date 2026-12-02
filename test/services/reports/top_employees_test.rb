# test/services/reports/top_employees_test.rb
require "test_helper"

class Reports::TopEmployeesTest < ActiveSupport::TestCase
  setup do
    @closed_at = Date.current.beginning_of_month.in_time_zone.change(hour: 18)

    orders(:paid).update_columns(closed_at: @closed_at)
    create_paid_order(user: users(:mesonero), quantity: 6, closed_at: @closed_at)
  end

  test "ranks employees by total sales" do
    report = Reports::TopEmployees.call(month: Date.current)

    assert_equal 2, report[:rows].size
    assert_equal users(:mesonero), report[:rows].first[:user]
    assert_equal 139.2, report[:rows].first[:total].to_f
    assert_equal users(:cajero), report[:rows].last[:user]
    assert_equal 60.0, report[:rows].last[:total].to_f
  end

  test "computes each employee's share of total sales" do
    report = Reports::TopEmployees.call(month: Date.current)

    assert_in_delta 69.9, report[:rows].first[:share_pct], 0.1
    assert_in_delta 30.1, report[:rows].last[:share_pct], 0.1
  end

  test "ignores orders closed on another month" do
    report = Reports::TopEmployees.call(month: Date.current.prev_month)

    assert_empty report[:rows]
    assert_equal 0, report[:total_sales]
  end

  private

  def create_paid_order(user:, quantity:, closed_at:)
    order = Order.new(user: user, opened_at: closed_at - 1.hour)
    order.order_details.build(dish: dishes(:refresco_resale), quantity: quantity)
    order.save!
    order.update_columns(status: "paid", closed_at: closed_at)
    order
  end
end
