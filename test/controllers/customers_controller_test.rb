# test/controllers/customers_controller_test.rb
require "test_helper"

class CustomersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    sign_in @admin
  end

  # --- INDEX ---
  test "GET index sin filtros muestra solo clientes activos" do
    get customers_url
    assert_response :success
    assert_includes response.body, "Ana María Rodríguez"
    assert_not_includes response.body, "Pedro Pérez" # fixture descartado
  end

  test "GET index con show_discarded incluye descartados" do
    get customers_url(show_discarded: true)
    assert_response :success
    assert_includes response.body, "Pedro Pérez"
  end

  test "GET index ordena por full_name" do
    get customers_url
    assert_response :success
    body = response.body
    assert body.index("Ana María") < body.index("Inversiones BonAP")
    assert body.index("Inversiones BonAP") < body.index("John Doe")
  end

  test "GET index busca por nombre parcial" do
    get customers_url(q: "Ana")
    assert_response :success
    assert_includes response.body, "Ana María Rodríguez"
    assert_not_includes response.body, "John Doe"
  end

  test "GET index busca por document_number" do
    get customers_url(q: "12345678")
    assert_response :success
    assert_includes response.body, "Ana María Rodríguez"
    assert_not_includes response.body, "John Doe"
  end

  test "GET index ignora q vacío o solo espacios" do
    get customers_url(q: "   ")
    assert_response :success
    assert_includes response.body, "Ana María Rodríguez"
    assert_includes response.body, "John Doe"
  end

  test "GET index pagina los resultados y conserva el filtro" do
    30.times do |i|
      Customer.create!(
        full_name: "Paginado #{format('%02d', i)}",
        document_number: "V-#{10_000_000 + i}"
      )
    end

    get customers_url(q: "Paginado", page: 2)

    assert_response :success
    assert_select "table.app-table tbody tr", count: 5
    assert_select "nav.pagy-bootstrap a.page-link[href*='q=Paginado']"
    assert_includes response.body, "26-30 de 30"
  end

  # --- SHOW ---
  test "GET show responde 200 para cliente activo" do
    get customer_url(customers(:ana))
    assert_response :success
    assert_includes response.body, "V-12345678"
  end

  # --- NEW ---
  test "GET new responde 200" do
    get new_customer_url
    assert_response :success
  end

  # --- CREATE HTML ---
  test "POST create con datos válidos crea cliente y redirige" do
    assert_difference("Customer.count", 1) do
      post customers_url, params: {
        customer: {
          full_name: "Nuevo Cliente",
          document_number: "V-11112222",
          phone: "0414-1112233",
          email: "nuevo@example.com"
        }
      }
    end
    assert_redirected_to customers_path
    assert_equal "Cliente creado correctamente.", flash[:notice]
  end

  test "POST create sin full_name renderiza new con 422" do
    assert_no_difference("Customer.count") do
      post customers_url, params: {
        customer: { full_name: "", document_number: "V-99998888" }
      }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "no puede estar en blanco"
  end

  test "POST create con document_number inválido renderiza new con 422" do
    assert_no_difference("Customer.count") do
      post customers_url, params: {
        customer: { full_name: "X", document_number: "12345" }
      }
    end
    assert_response :unprocessable_entity
  end

  # --- CREATE JSON ---
  test "POST create JSON devuelve 201 con datos del cliente" do
    assert_difference("Customer.count", 1) do
      post customers_url, params: {
        customer: {
          full_name: "Cliente JSON",
          document_number: "V-22223333",
          phone: "0414-2223344"
        }
      }, as: :json
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal "Cliente JSON", json["full_name"]
    assert_equal "V-22223333", json["document_number"]
    assert json["id"].present?
  end

  test "POST create JSON inválido devuelve 422 con errores" do
    assert_no_difference("Customer.count") do
      post customers_url, params: {
        customer: { full_name: "", document_number: "V-33334444" }
      }, as: :json
    end
    assert_response :unprocessable_entity
    json = JSON.parse(response.body)
    assert json["errors"].any?
  end

  # --- UPDATE ---
  test "PATCH update con datos válidos actualiza y redirige" do
    customer = customers(:ana)
    patch customer_url(customer), params: {
      customer: { full_name: "Ana Actualizada" }
    }
    assert_redirected_to customers_path
    assert_equal "Cliente actualizado correctamente.", flash[:notice]
    assert_equal "Ana Actualizada", customer.reload.full_name
  end

  test "PATCH update con document_number inválido renderiza edit con 422" do
    customer = customers(:ana)
    patch customer_url(customer), params: {
      customer: { document_number: "12345" }
    }
    assert_response :unprocessable_entity
  end

  # --- DESTROY ---
  test "DELETE destroy descarta al cliente sin borrarlo" do
    customer = customers(:ana)
    assert_no_difference("Customer.count") do
      delete customer_url(customer)
    end
    assert_redirected_to customers_path
    assert_equal "Cliente descartado.", flash[:notice]
    assert customer.reload.discarded?
  end

  # --- RESTORE ---
  test "PATCH restore restaura un cliente descartado" do
    customer = customers(:descartado)
    assert customer.discarded?

    patch restore_customer_url(customer)

    assert_redirected_to customers_path(show_discarded: true)
    assert_equal "Cliente restaurado.", flash[:notice]
    assert_not customer.reload.discarded?
  end

  # --- AUTORIZACIÓN ---
  test "sin sesión no puede acceder al index" do
    sign_out @admin
    get customers_url
    assert_response :redirect
  end
end