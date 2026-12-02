# test/models/user_test.rb
require "test_helper"

class UserTest < ActiveSupport::TestCase
  # ---------- §20: email único ----------

  test "email must be unique" do
    dup = User.new(email: "admin@example.com", username: "otro",
                   password: "password123", password_confirmation: "password123")
    assert_not dup.valid?
    assert_includes dup.errors[:email], "ya está registrado"
  end

  # ---------- §20: username único entre no descartados ----------

  test "username must be unique among kept" do
    dup = User.new(email: "nuevo@example.com", username: "admin",
                   password: "password123", password_confirmation: "password123")
    assert_not dup.valid?
    assert_includes dup.errors[:username], "ya está registrado"
  end

  test "username can repeat if the other one is discarded" do
    u = User.new(email: "nuevo@example.com", username: "descartado",
                 password: "password123", password_confirmation: "password123")
    assert u.valid?, u.errors.full_messages.inspect
  end

  test "username must be present" do
    u = User.new(email: "sinusername@example.com", username: nil,
                 password: "password123", password_confirmation: "password123")
    assert_not u.valid?
    assert_includes u.errors[:username], "no puede estar en blanco"
  end

  # ---------- §20: role_id opcional ----------

  test "role is optional" do
    u = User.new(email: "sinrol@example.com", username: "sinrol",
                 password: "password123", password_confirmation: "password123")
    assert u.valid?, u.errors.full_messages.inspect
    assert_nil u.role
  end

  # ---------- §20: soft delete ----------

  test "user supports discard" do
    u = users(:cajero)
    assert u.respond_to?(:discard)
    u.discard
    assert u.discarded?
  end

  # ---------- 🔴 Vulnerabilidad A: login bloqueado para descartados ----------

  test "kept user can authenticate" do
    u = users(:cajero)
    assert u.active_for_authentication?
  end

  test "discarded user cannot authenticate (VULNERABILIDAD A CORREGIDA)" do
    u = users(:descartado)
    assert u.discarded?
    assert_not u.active_for_authentication?,
      "Un usuario descartado NO debe poder autenticarse (§20 / §25 #1)"
  end

  test "discarded user has account_discarded inactive message" do
    u = users(:descartado)
    assert_equal :account_discarded, u.inactive_message
  end

  # ---------- §20: audit except ----------

  test "user audits only name, username, role_id, discarded_at" do
    skip "Verificar en Fase 8 (transversal de auditoría)."
  end

  # ---------- §25 #7: no auto-descarte en modelo ----------

  test "cannot discard self in model" do
    skip "DEUDA §25 #7: solo validado en UsersController#destroy, no en modelo."
  end
end