# app/services/reports/monthly_sales.rb
module Reports
  # Ventas de un mes: totales, desglose diario, métodos de pago y productos
  # más vendidos. Solo considera órdenes pagadas (`paid`).
  class MonthlySales < ApplicationService
    def initialize(month: Date.current)
      @month = month.to_date.beginning_of_month
    end

    def call
      {
        month: month,
        totals: totals,
        days: days,
        by_payment_type: by_payment_type,
        top_products: top_products
      }
    end

    private

    attr_reader :month

    def range
      @range ||= month.all_month
    end

    def orders
      @orders ||= Order.paid
                       .where(closed_at: range)
                       .includes(:user, payments: { payment_details: :payment_type })
                       .to_a
    end

    def order_ids
      @order_ids ||= orders.map(&:id)
    end

    def totals
      @totals ||= begin
        total = orders.sum { |order| order.total.to_d }

        {
          orders_count: orders.size,
          subtotal: orders.sum { |order| order.subtotal.to_d },
          tax: orders.sum { |order| order.tax.to_d },
          tip: orders.sum { |order| order.tip.to_d },
          total: total,
          average_ticket: orders.empty? ? 0.to_d : (total / orders.size).round(2)
        }
      end
    end

    def days
      @days ||= orders
                .group_by { |order| order.closed_at.to_date }
                .sort_by { |day, _orders| day }
                .map do |day, day_orders|
                  {
                    date: day,
                    orders_count: day_orders.size,
                    subtotal: day_orders.sum { |order| order.subtotal.to_d },
                    tax: day_orders.sum { |order| order.tax.to_d },
                    tip: day_orders.sum { |order| order.tip.to_d },
                    total: day_orders.sum { |order| order.total.to_d }
                  }
                end
    end

    def by_payment_type
      @by_payment_type ||= PaymentDetail
                           .joins(:payment, :payment_type)
                           .where(payments: { order_id: order_ids })
                           .group("payment_types.name")
                           .sum(:amount)
                           .sort_by { |_name, amount| -amount.to_d }
                           .to_h
    end

    def top_products
      @top_products ||= begin
        product_name = Arel.sql("COALESCE(dishes.name, combos.name)")

        rows = OrderDetail
               .joins(:order)
               .left_joins(:dish, :combo)
               .where(orders: { id: order_ids })
               .where.not(order_details: { status: "cancelled" })
               .group(product_name)
               .order(Arel.sql("SUM(order_details.quantity) DESC"))
               .limit(10)
               .pluck(product_name, Arel.sql("SUM(order_details.quantity)"), Arel.sql("SUM(order_details.subtotal)"))

        rows.map do |name, quantity, subtotal|
          { name: name, quantity: quantity.to_i, subtotal: subtotal.to_d }
        end
      end
    end
  end
end
