# test/controllers/reports_controller_test.rb
require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  test "admin can see reports index" do
    sign_in users(:admin)

    get reports_path

    assert_response :success
    assert_match "Cierre de caja", response.body
    assert_match "Ventas mensuales", response.body
    assert_match "Mejores empleados", response.body
  end

  test "gerente can see every report" do
    sign_in users(:gerente)

    get reports_path
    assert_response :success

    get cash_closing_reports_path(date: Date.current)
    assert_response :success

    get monthly_sales_reports_path(month: Date.current.strftime("%Y-%m"))
    assert_response :success

    get top_employees_reports_path(month: Date.current.strftime("%Y-%m"))
    assert_response :success
  end

  test "cajero can see cash closing but not other reports" do
    sign_in users(:cajero)

    get reports_path
    assert_response :success
    assert_match "Cierre de caja", response.body
    assert_no_match(/Ventas mensuales/, response.body)

    get cash_closing_reports_path(date: Date.current)
    assert_response :success

    get monthly_sales_reports_path(month: Date.current.strftime("%Y-%m"))
    assert_redirected_to root_path
    assert_equal "No tienes permiso para acceder a esta sección.", flash[:alert]
  end

  test "unauthorized report in pdf format returns forbidden" do
    sign_in users(:cajero)

    get monthly_sales_reports_path(month: Date.current.strftime("%Y-%m"), format: :pdf)

    assert_response :forbidden
  end

  test "cocinero and mesonero cannot see reports" do
    [ users(:cocinero), users(:mesonero) ].each do |user|
      sign_in user

      get reports_path

      assert_redirected_to root_path
      assert_equal "No tienes permiso para acceder a esta sección.", flash[:alert]

      sign_out user
    end
  end

  test "cash closing shows the day totals" do
    order = orders(:paid)
    order.update_columns(closed_at: Time.current.change(hour: 12, min: 0, sec: 0))

    sign_in users(:cajero)
    get cash_closing_reports_path(date: Date.current)

    assert_response :success
    assert_match "Total vendido", response.body
    assert_match "$ 60,00", response.body
  end

  test "cash closing can be rendered as pdf" do
    skip "wkhtmltopdf no está instalado" unless pdf_binary_available?

    sign_in users(:cajero)
    get cash_closing_reports_path(date: Date.current, format: :pdf)

    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert response.body.start_with?("%PDF")
  end

  private

  def pdf_binary_available?
    exe_path = WickedPdf.config[:exe_path]

    exe_path.present? && File.executable?(exe_path)
  end
end
