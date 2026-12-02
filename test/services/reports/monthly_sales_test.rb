# test/services/reports/monthly_sales_test.rb
require "test_helper"

class Reports::MonthlySalesTest < ActiveSupport::TestCase
  setup do
    @paid_order = orders(:paid)
    @paid_order.update_columns(
      closed_at: Date.current.beginning_of_month.in_time_zone.change(hour: 18)
    )
  end

  test "aggregates paid orders of the month" do
    report = Reports::MonthlySales.call(month: Date.current)

    assert_equal 1, report[:totals][:orders_count]
    assert_equal 60.0, report[:totals][:total].to_f
    assert_equal 50.0, report[:totals][:subtotal].to_f
  end

  test "groups sales by day" do
    report = Reports::MonthlySales.call(month: Date.current)

    assert_equal 1, report[:days].size
    assert_equal Date.current.beginning_of_month, report[:days].first[:date]
    assert_equal 60.0, report[:days].first[:total].to_f
  end

  test "lists best selling products" do
    report = Reports::MonthlySales.call(month: Date.current)

    assert_equal 1, report[:top_products].size
    assert_equal "Refresco lata", report[:top_products].first[:name]
    assert_equal 1, report[:top_products].first[:quantity]
    assert_equal 50.0, report[:top_products].first[:subtotal].to_f
  end

  test "ignores orders closed on another month" do
    report = Reports::MonthlySales.call(month: Date.current.prev_month)

    assert_equal 0, report[:totals][:orders_count]
    assert_empty report[:days]
    assert_empty report[:top_products]
  end
end
