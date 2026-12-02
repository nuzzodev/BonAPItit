# test/services/reports/cash_closing_test.rb
require "test_helper"

class Reports::CashClosingTest < ActiveSupport::TestCase
  setup do
    @paid_order = orders(:paid)
    @paid_order.update_columns(closed_at: Time.current.change(hour: 12, min: 0, sec: 0))

    payments(:paid_cash).payment_details.build(
      payment_type: payment_types(:efectivo_bs),
      amount: 60
    ).save!
  end

  test "aggregates paid orders of the day" do
    report = Reports::CashClosing.call(date: Date.current)

    assert_equal 1, report[:totals][:orders_count]
    assert_equal 60.0, report[:totals][:total].to_f
    assert_equal 50.0, report[:totals][:subtotal].to_f
    assert_equal 8.0, report[:totals][:tax].to_f
    assert_equal 2.0, report[:totals][:tip].to_f
  end

  test "breaks payments down by payment type" do
    report = Reports::CashClosing.call(date: Date.current)

    assert_equal({ "Efectivo $" => 60.0 }, report[:by_payment_type].transform_values(&:to_f))
  end

  test "breaks sales down by employee" do
    report = Reports::CashClosing.call(date: Date.current)

    assert_equal users(:cajero), report[:by_employee].first[:user]
    assert_equal 1, report[:by_employee].first[:orders_count]
  end

  test "ignores orders closed on another day" do
    report = Reports::CashClosing.call(date: Date.current - 1)

    assert_equal 0, report[:totals][:orders_count]
    assert_empty report[:orders]
    assert_empty report[:by_payment_type]
  end
end
