# test/models/setting_test.rb
require "test_helper"

class SettingTest < ActiveSupport::TestCase
  # ---------- §22: key único ----------

  test "key must be unique" do
    dup = Setting.new(key: "tax_rate", value: "0.20")
    assert_not dup.valid?
    assert_includes dup.errors[:key], "ya está registrado"
  end

  test "key must be present" do
    s = Setting.new(key: nil, value: "x")
    assert_not s.valid?
    assert_includes s.errors[:key], "no puede estar en blanco"
  end

  # ---------- §22: find_or_initialize_by on-demand ----------

  test "find_or_initialize_by creates on demand" do
    s = Setting.find_or_initialize_by(key: "nonexistent_key")
    assert s.new_record?
    assert_equal "nonexistent_key", s.key
  end

  # ---------- §22: tax_rate como fracción ----------

  test "tax_rate is stored as fraction, not percentage" do
    skip "BLOQUEADO por Bug §22: Setting no implementa self.[] ni castea value. " \
         "Setting['tax_rate'] devuelve string '0.16', no Float 0.16. " \
         "Corregir antes de Fase 6 (Orders::Pay)."
  end

  # ---------- §22: theme solo UI ----------

  test "theme is NOT validated in model (UI-only)" do
    # Usar una key NUEVA para no chocar con uniqueness de key.
    s = Setting.new(key: "theme_test", value: "invalid_theme")
    assert s.valid?, "Modelo acepta cualquier theme; validación es solo de UI. " \
                     "Errores: #{s.errors.full_messages.inspect}"
  end

  # ---------- Deuda nueva: value nullable ----------

  test "value is currently nullable (DEUDA NUEVA)" do
    skip "DEUDA NUEVA (§22): schema permite value NULL y modelo no valida presence. " \
         "tax_rate nil rompería Orders::Pay. Agregar validates :value, presence: true " \
         "o al menos presence para claves críticas."
  end

  test "CURRENT BEHAVIOR: setting with nil value is valid" do
    # Tripwire: si se agrega presence a value, este test falla y hay que actualizarlo.
    s = settings(:setting_sin_valor)
    assert s.valid?, "Hoy value nil es válido; corregir §22 deuda nueva"
  end
end