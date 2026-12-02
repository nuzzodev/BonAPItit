# app/services/reports/cash_closing.rb
module Reports
  # Cierre de caja de un día: ventas cobradas, desglose por método de pago
  # y por empleado, más el listado de órdenes cerradas.
  class CashClosing < ApplicationService
    def initialize(date: Date.current)
      @date = date.to_date
    end

    def call
      {
        date: date,
        orders: orders,
        totals: totals,
        by_payment_type: by_payment_type,
        by_employee: by_employee
      }
    end

    private

    attr_reader :date

    def orders
      @orders ||= Order.paid
                       .where(closed_at: date.all_day)
                       .includes(:customer, :user, payments: { payment_details: :payment_type })
                       .order(:closed_at)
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

    def by_payment_type
      @by_payment_type ||= PaymentDetail
                           .joins(:payment, :payment_type)
                           .where(payments: { order_id: order_ids })
                           .group("payment_types.name")
                           .sum(:amount)
                           .sort_by { |_name, amount| -amount.to_d }
                           .to_h
    end

    def by_employee
      @by_employee ||= orders
                       .group_by(&:user)
                       .map do |user, user_orders|
                         {
                           user: user,
                           orders_count: user_orders.size,
                           total: user_orders.sum { |order| order.total.to_d }
                         }
                       end
                       .sort_by { |row| -row[:total] }
    end
  end
end
