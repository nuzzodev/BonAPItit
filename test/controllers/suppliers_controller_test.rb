# test/controllers/suppliers_controller_test.rb
require "test_helper"

class SuppliersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    sign_in @admin
  end

  # --- INDEX ---
  test "GET index sin filtros muestra solo proveedores activos" do
    get suppliers_url
    assert_response :success
    assert_includes response.body, "Distribuidora El Sol"
    assert_not_includes response.body, "Proveedor Viejo"
  end

  test "GET index con show_discarded incluye descartados" do
    get suppliers_url(show_discarded: true)
    assert_response :success
    assert_includes response.body, "Proveedor Viejo"
  end

  test "GET index ordena por name" do
    get suppliers_url
    assert_response :success
    body = response.body
    assert body.index("Distribuidora El Sol") < body.index("Ente Público X")
    assert body.index("Ente Público X") < body.index("Importaciones Andinas")
  end

  test "GET index busca por nombre parcial" do
    get suppliers_url(q: "Distribuidora")
    assert_response :success
    assert_includes response.body, "Distribuidora El Sol"
    assert_not_includes response.body, "Importaciones Andinas"
  end

  test "GET index busca por rif" do
    get suppliers_url(q: "12345678")
    assert_response :success
    assert_includes response.body, "Distribuidora El Sol"
    assert_not_includes response.body, "Importaciones Andinas"
  end

  test "GET index ignora q vacío o solo espacios" do
    get suppliers_url(q: "   ")
    assert_response :success
    assert_includes response.body, "Distribuidora El Sol"
    assert_includes response.body, "Importaciones Andinas"
  end

  # --- SHOW ---
  test "GET show responde 200 para proveedor activo" do
    get supplier_url(suppliers(:proveedor_nacional))
    assert_response :success
    assert_includes response.body, "J-12345678"
  end

  # --- NEW ---
  test "GET new responde 200" do
    get new_supplier_url
    assert_response :success
  end

  # --- CREATE ---
  test "POST create con datos válidos crea proveedor y redirige" do
    assert_difference("Supplier.count", 1) do
      post suppliers_url, params: {
        supplier: {
          name: "Nuevo Proveedor, C.A.",
          rif: "J-33334444",
          phone: "0412-5559999",
          location: "Valencia",
          email: "nuevo@proveedor.com"
        }
      }
    end
    assert_redirected_to suppliers_path
    assert_equal "Proveedor creado correctamente.", flash[:notice]
  end

  test "POST create sin name renderiza new con 422" do
    assert_no_difference("Supplier.count") do
      post suppliers_url, params: {
        supplier: { name: "", rif: "J-55556666" }
      }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "no puede estar en blanco"
  end

  test "POST create con rif inválido renderiza new con 422" do
    assert_no_difference("Supplier.count") do
      post suppliers_url, params: {
        supplier: { name: "Malo", rif: "12345" }
      }
    end
    assert_response :unprocessable_entity
  end

  test "POST create con rif duplicado renderiza new con 422" do
    assert_no_difference("Supplier.count") do
      post suppliers_url, params: {
        supplier: {
          name: "Duplicado",
          rif: suppliers(:proveedor_nacional).rif
        }
      }
    end
    assert_response :unprocessable_entity
  end

  # --- UPDATE ---
  test "PATCH update con datos válidos actualiza y redirige" do
    supplier = suppliers(:proveedor_nacional)
    patch supplier_url(supplier), params: {
      supplier: { name: "Distribuidora El Sol Renombrada" }
    }
    assert_redirected_to suppliers_path
    assert_equal "Proveedor actualizado correctamente.", flash[:notice]
    assert_equal "Distribuidora El Sol Renombrada", supplier.reload.name
  end

  test "PATCH update con rif inválido renderiza edit con 422" do
    patch supplier_url(suppliers(:proveedor_nacional)), params: {
      supplier: { rif: "12345" }
    }
    assert_response :unprocessable_entity
  end

  # --- DESTROY ---
  test "DELETE destroy descarta al proveedor sin borrarlo" do
    supplier = suppliers(:proveedor_nacional)
    assert_no_difference("Supplier.count") do
      delete supplier_url(supplier)
    end
    assert_redirected_to suppliers_path
    assert_equal "Proveedor descartado.", flash[:notice]
    assert supplier.reload.discarded?
  end

  # --- RESTORE ---
  test "PATCH restore restaura un proveedor descartado" do
    supplier = suppliers(:proveedor_descartado)
    assert supplier.discarded?

    patch restore_supplier_url(supplier)

    assert_redirected_to suppliers_path(show_discarded: true)
    assert_equal "Proveedor restaurado.", flash[:notice]
    assert_not supplier.reload.discarded?
  end

  # --- AUTORIZACIÓN ---
  test "sin sesión no puede acceder al index" do
    sign_out @admin
    get suppliers_url
    assert_response :redirect
  end
end