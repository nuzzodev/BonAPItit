# test/models/customer_test.rb
require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  # --- Fixtures ---
  test "los fixtures se cargan correctamente" do
    assert_equal 4, Customer.count
    assert_equal "Ana María Rodríguez", customers(:ana).full_name
  end

  # --- Validaciones básicas ---
  test "es válido con datos correctos" do
    assert customers(:ana).valid?
  end

  test "no es válido sin full_name" do
    customer = customers(:ana)
    customer.full_name = nil
    assert_not customer.valid?
    assert customer.errors.of_kind?(:full_name, :blank)
  end

  test "no es válido sin document_number" do
    customer = Customer.new(full_name: "Sin doc")
    assert_not customer.valid?
    assert customer.errors.of_kind?(:document_number, :blank)
  end

  # --- Formato de documento ---
  test "rechaza document_number con formato inválido" do
    customer = customers(:ana)
    customer.document_number = "12345"
    assert_not customer.valid?
    assert customer.errors.of_kind?(:document_number, :invalid)
  end

  test "acepta documentos V-, E- y J-" do
    %w[V-21245454 E-48787245 J-555555].each do |doc|
      customer = Customer.new(full_name: "Test #{doc}", document_number: doc)
      assert customer.valid?, "Esperaba válido #{doc}: #{customer.errors.full_messages.join(', ')}"
    end
  end

  test "rechaza letra de documento distinta a V/E/J/P/G" do
    customer = Customer.new(full_name: "Test", document_number: "X-12345678")
    assert_not customer.valid?
    assert customer.errors.of_kind?(:document_number, :invalid)
  end

  # --- Normalización ---
  test "normaliza document_number sin guion" do
    customer = Customer.new(full_name: "Test", document_number: "v12345678")
    customer.valid?
    assert_equal "V-12345678", customer.document_number
  end

  test "normaliza document_number con puntos" do
    customer = Customer.new(full_name: "Test", document_number: "V.12.345.678")
    customer.valid?
    assert_equal "V-12345678", customer.document_number
  end

  test "normaliza document_number en minúsculas" do
    customer = Customer.new(full_name: "Test", document_number: "e-12345678")
    customer.valid?
    assert_equal "E-12345678", customer.document_number
  end

  # --- Unicidad ---
  test "no permite document_number duplicado entre activos" do
    duplicado = Customer.new(
      full_name: "Duplicado",
      document_number: customers(:ana).document_number
    )
    assert_not duplicado.valid?
    assert duplicado.errors.of_kind?(:document_number, :taken)
  end

  test "permite reutilizar document_number de un cliente descartado" do
    reutilizado = Customer.new(
      full_name: "Nuevo con doc viejo",
      document_number: customers(:descartado).document_number
    )
    assert reutilizado.valid?, reutilizado.errors.full_messages.join(", ")
  end

  # --- Discard ---
  test "discard mueve al cliente al scope discarded" do
    customer = customers(:ana)
    customer.discard
    assert customer.discarded?
    assert_not_includes Customer.kept, customer
    assert_includes Customer.discarded, customer
  end

  test "undiscard lo devuelve al scope kept" do
    customer = customers(:descartado)
    customer.undiscard
    assert_not customer.discarded?
    assert_includes Customer.kept, customer
  end

  # --- Teléfono (opcional) ---
  test "acepta phone en blanco" do
    customer = Customer.new(
      full_name: "Sin teléfono",
      document_number: "V-55556666",
      phone: ""
    )
    assert customer.valid?
  end

  test "rechaza phone con formato inválido" do
    customer = Customer.new(
      full_name: "Tel malo",
      document_number: "V-55556677",
      phone: "123"
    )
    assert_not customer.valid?
    assert customer.errors.of_kind?(:phone, :invalid)
  end

  test "acepta phone venezolano válido" do
    customer = Customer.new(
      full_name: "Tel bueno",
      document_number: "V-55556688",
      phone: "0414-1234567"
    )
    assert customer.valid?, customer.errors.full_messages.join(", ")
  end
end