class DashboardController < ApplicationController
  def index
    authorize! :read, :dashboard

    @open_orders_count = visible_orders.where(status: %w[open in_preparation ready served]).count
    @pending_wastes_count = visible_wastes.where(status: "pending").count
    @today_sales_total = today_sales_total
    @orders_in_preparation_count = visible_orders.where(status: "in_preparation").count
  end

  private

  def visible_orders
    if current_user.role&.name == "Mesonero"
      Order.where(user_id: current_user.id)
    else
      Order.all
    end
  end

  def visible_wastes
    if %w[Administrador Gerente].include?(current_user.role&.name)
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
end