# app/services/reports/top_employees.rb
module Reports
  # Ranking de empleados por ventas cobradas en un mes.
  #
  # La orden pertenece al mesonero que la atendió (`Order#user`), así que el
  # ranking mide ventas atribuidas a cada empleado, no quién las cobró.
  class TopEmployees < ApplicationService
    def initialize(month: Date.current, limit: 10)
      @month = month.to_date.beginning_of_month
      @limit = limit
    end

    def call
      rows = ranking
      total_sales = rows.sum { |row| row[:total] }

      rows.each do |row|
        row[:share_pct] = total_sales.zero? ? 0 : (row[:total] / total_sales * 100).round(1)
      end

      {
        month: month,
        rows: rows.first(limit),
        total_sales: total_sales
      }
    end

    private

    attr_reader :month, :limit

    def ranking
      @ranking ||= Order.paid
                        .where(closed_at: month.all_month)
                        .includes(:user)
                        .group_by(&:user)
                        .map do |user, orders|
                          total = orders.sum { |order| order.total.to_d }

                          {
                            user: user,
                            role_name: user.role&.name || "Sin rol",
                            orders_count: orders.size,
                            tips: orders.sum { |order| order.tip.to_d },
                            total: total,
                            average_ticket: orders.empty? ? 0.to_d : (total / orders.size).round(2)
                          }
                        end
                        .sort_by { |row| -row[:total] }
    end
  end
end
