# test/models/supplier_test.rb
require "test_helper"

class SupplierTest < ActiveSupport::TestCase
  test "los fixtures se cargan correctamente" do
    assert_equal 4, Supplier.count
    assert_equal "Distribuidora El Sol, C.A.", suppliers(:proveedor_nacional).name
  end

  test "es válido con datos correctos" do
    assert suppliers(:proveedor_nacional).valid?
  end

  test "no es válido sin name" do
    supplier = suppliers(:proveedor_nacional)
    supplier.name = nil
    assert_not supplier.valid?
    assert supplier.errors.of_kind?(:name, :blank)
  end

  test "no es válido sin rif" do
    supplier = Supplier.new(name: "Sin RIF")
    assert_not supplier.valid?
    assert supplier.errors.of_kind?(:rif, :blank)
  end

  test "rechaza rif con formato inválido" do
    supplier = suppliers(:proveedor_nacional)
    supplier.rif = "12345"
    assert_not supplier.valid?
    assert supplier.errors.of_kind?(:rif, :invalid)
  end

  test "rechaza rif con letra no permitida" do
    supplier = Supplier.new(name: "Malo", rif: "Z-12345678")
    assert_not supplier.valid?
    assert supplier.errors.of_kind?(:rif, :invalid)
  end

  test "acepta rif con prefijos V, E, J, P y G" do
    %w[V E J P G].each_with_index do |prefix, i|
      supplier = Supplier.new(name: "Test #{prefix}", rif: "#{prefix}-#{90_000_001 + i}")
      assert supplier.valid?, "Esperaba válido #{prefix}: #{supplier.errors.full_messages.join(', ')}"
    end
  end

  test "normaliza rif sin guion" do
    supplier = Supplier.new(name: "Test", rif: "j12345678")
    supplier.valid?
    assert_equal "J-12345678", supplier.rif
  end

  test "normaliza rif con puntos" do
    supplier = Supplier.new(name: "Test", rif: "J.12.345.678")
    supplier.valid?
    assert_equal "J-12345678", supplier.rif
  end

  test "normaliza rif en minúsculas" do
    supplier = Supplier.new(name: "Test", rif: "g-12345678")
    supplier.valid?
    assert_equal "G-12345678", supplier.rif
  end

  test "no permite rif duplicado entre activos" do
    duplicado = Supplier.new(
      name: "Duplicado",
      rif: suppliers(:proveedor_nacional).rif
    )
    assert_not duplicado.valid?
    assert duplicado.errors.of_kind?(:rif, :taken)
  end

  test "no permite rif duplicado aunque venga en otro formato" do
    duplicado = Supplier.new(
      name: "Duplicado sin guion",
      rif: suppliers(:proveedor_nacional).rif.delete("-")
    )
    assert_not duplicado.valid?
    assert duplicado.errors.of_kind?(:rif, :taken)
  end

  test "permite reutilizar rif de un proveedor descartado" do
    reutilizado = Supplier.new(
      name: "Nuevo con RIF viejo",
      rif: suppliers(:proveedor_descartado).rif
    )
    assert reutilizado.valid?, reutilizado.errors.full_messages.join(", ")
  end

  test "discard mueve al proveedor al scope discarded" do
    supplier = suppliers(:proveedor_nacional)
    supplier.discard
    assert supplier.discarded?
    assert_not_includes Supplier.kept, supplier
    assert_includes Supplier.discarded, supplier
  end

  test "undiscard lo devuelve al scope kept" do
    supplier = suppliers(:proveedor_descartado)
    supplier.undiscard
    assert_not supplier.discarded?
    assert_includes Supplier.kept, supplier
  end

  test "acepta phone en blanco" do
    supplier = Supplier.new(name: "Sin tel", rif: "V-55556666", phone: "")
    assert supplier.valid?
  end

  test "rechaza phone con formato inválido" do
    supplier = Supplier.new(name: "Tel malo", rif: "V-55556677", phone: "123")
    assert_not supplier.valid?
    assert supplier.errors.of_kind?(:phone, :invalid)
  end
end