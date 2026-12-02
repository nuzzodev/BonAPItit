# test/models/role_test.rb
require "test_helper"

class RoleTest < ActiveSupport::TestCase
  # §21: name único entre no descartados
  test "name must be unique among kept" do
    dup = Role.new(name: "Administrador")
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "name can repeat if the other one is discarded" do
    r = Role.new(name: "Rol viejo")
    assert r.valid?, r.errors.full_messages.inspect
  end

  # §21: soft delete
  test "role supports discard" do
    r = roles(:cajero)
    assert r.respond_to?(:discard)
    r.discard
    assert r.discarded?
  end

  # §25 #6: deuda
  test "cannot discard a role with active users" do
    skip "DEUDA §25 #6: validar en modelo, hoy solo en RolesController#destroy. " \
         "Actualmente discard SÍ permite descartar con usuarios activos."
  end

  # Tripwire: documenta comportamiento actual.
  # Si se implementa §25 #6, este test falla y hay que actualizarlo.
  test "CURRENT BEHAVIOR: discard allows role with active users" do
    role = roles(:cajero)            # users.yml tiene un user con role: cajero
    user = users(:cajero)
    assert_equal role, user.role

    role.discard
    assert role.discarded?, "Hoy se permite descartar; corregir §25 #6"
  end
end