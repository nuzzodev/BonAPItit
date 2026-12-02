# test/controllers/invoices_controller_test.rb
require "test_helper"

class InvoicesControllerTest < ActionDispatch::IntegrationTest
  test "cajero sees the invoice of a paid order" do
    payments(:paid_cash).payment_details.build(
      payment_type: payment_types(:efectivo_bs),
      amount: 60
    ).save!

    sign_in users(:cajero)
    get order_invoice_path(orders(:paid))

    assert_response :success
    assert_match "Factura", response.body
    assert_match "Refresco lata", response.body
    assert_match "$ 60,00", response.body
    assert_match "Efectivo $", response.body
  end

  test "mesonero sees the invoice of their own order" do
    sign_in users(:mesonero)

    get order_invoice_path(orders(:open))

    assert_response :success
    assert_match "Factura", response.body
    assert_match "Consumidor final", response.body
  end

  test "mesonero cannot see the invoice of another employee's order" do
    sign_in users(:mesonero)

    get order_invoice_path(orders(:paid))

    assert_redirected_to root_path
    assert_equal "No tienes permiso para acceder a esta sección.", flash[:alert]
  end

  test "cocinero can read an order invoice" do
    sign_in users(:cocinero)

    get order_invoice_path(orders(:paid))

    assert_response :success
  end

  test "invoice can be rendered as pdf" do
    skip "wkhtmltopdf no está instalado" unless pdf_binary_available?

    sign_in users(:cajero)
    get order_invoice_path(orders(:paid), format: :pdf)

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
