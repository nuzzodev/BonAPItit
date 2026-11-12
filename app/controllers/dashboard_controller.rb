class DashboardController < ApplicationController
  def index
    authorize! :read, :dashboard

    # KPIs
    @open_orders_count = visible_orders.where(status: %w[open in_preparation ready served]).count
    @orders_in_preparation_count = visible_orders.where(status: "in_preparation").count
    @pending_wastes_count = visible_wastes.where(status: "pending").count
    @today_sales_total = today_sales_total

    # Comparativa con ayer
    @yesterday_sales_total = yesterday_sales_total
    @sales_variation_pct = sales_variation_pct

    # Charts
    @sales_by_hour = sales_by_hour
    @sales_last_7_days = sales_last_7_days
    @orders_by_status = orders_by_status
    @top_dishes = top_dishes
    @top_combos = top_combos

    # Actividad reciente
    @recent_orders = visible_orders.order(created_at: :desc).limit(5).includes(:customer, :user)
    @recent_wastes = visible_wastes.order(created_at: :desc).limit(5).includes(:ingredient, :dish, :reported_by)
  end

  private

  def visible_orders
    @visible_orders ||= if current_user.role&.name == "Mesonero"
      Order.where(user_id: current_user.id)
    else
      Order.all
    end
  end

  def visible_wastes
    @visible_wastes ||= if %w[Administrador Gerente].include?(current_user.role&.name)
      Waste.all
    else
      Waste.where(reported_by_id: current_user.id)
    end
  end

  def today_sales_total
    Order.where(status: "paid")
         .where(closed_at: Time.current.all_day)
         .sum(:total)
  end

  def yesterday_sales_total
    yesterday = 1.day.ago
    Order.where(status: "paid")
         .where(closed_at: yesterday.all_day)
         .sum(:total)
  end

  def sales_variation_pct
    return nil if @yesterday_sales_total.zero?
    ((@today_sales_total - @yesterday_sales_total) / @yesterday_sales_total * 100).round(1)
  end

  def sales_by_hour
    Order.where(status: "paid")
         .where(closed_at: Time.current.all_day)
         .group_by_hour(:closed_at, format: "%H:00")
         .sum(:total)
  end

  def sales_last_7_days
    Order.where(status: "paid")
         .where(closed_at: 7.days.ago..Time.current)
         .group_by_day(:closed_at, format: "%a %d")
         .sum(:total)
  end

  def orders_by_status
    visible_orders.group(:status).count
  end

  def top_dishes
    OrderDetail.joins(:order, :dish)
               .where(orders: { id: visible_orders.select(:id), status: "paid" })
               .where(created_at: 30.days.ago..Time.current)
               .group("dishes.name")
               .order("sum(order_details.quantity) DESC")
               .limit(5)
               .sum(:quantity)
  end

  def top_combos
    OrderDetail.joins(:order, :combo)
               .where(orders: { id: visible_orders.select(:id), status: "paid" })
               .where(created_at: 30.days.ago..Time.current)
               .group("combos.name")
               .order("sum(order_details.quantity) DESC")
               .limit(5)
               .sum(:quantity)
  end
end