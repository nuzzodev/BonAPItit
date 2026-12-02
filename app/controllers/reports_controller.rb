# app/controllers/reports_controller.rb
class ReportsController < ApplicationController
  include PdfRenderable

  def index
    authorize! :read, :reports
  end

  def cash_closing
    authorize! :read, :cash_closing

    @date = parse_date(params[:date])
    @report = Reports::CashClosing.call(date: @date)

    render_report("reports/cash_closing", "cierre-de-caja-#{@date.iso8601}")
  end

  def monthly_sales
    authorize! :read, :monthly_sales

    @month = parse_month(params[:month])
    @report = Reports::MonthlySales.call(month: @month)

    render_report("reports/monthly_sales", "ventas-mensuales-#{@month.strftime('%Y-%m')}")
  end

  def top_employees
    authorize! :read, :top_employees

    @month = parse_month(params[:month])
    @report = Reports::TopEmployees.call(month: @month)

    render_report("reports/top_employees", "mejores-empleados-#{@month.strftime('%Y-%m')}")
  end

  private

  def render_report(template, filename)
    respond_to do |format|
      format.html { render template, layout: "pdf" }
      format.pdf { render_pdf_report(template, filename) }
    end
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue Date::Error
    Date.current
  end

  def parse_month(value)
    Date.strptime(value.to_s, "%Y-%m")
  rescue Date::Error
    Date.current.beginning_of_month
  end
end
