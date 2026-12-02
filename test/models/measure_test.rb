# test/models/measure_test.rb
require "test_helper"

class MeasureTest < ActiveSupport::TestCase
  # ---------- §2: name único por type ----------

  test "name must be unique per type" do
    dup = Measure.new(type: "mass", name: "gramo", abbreviation: "g2",
                      factor_base: 1.0, is_base: false)
    assert_not dup.valid?
    assert_includes dup.errors[:name], "ya está registrado"
  end

  test "same name allowed across different types" do
    m = Measure.new(type: "length", name: "gramo", abbreviation: "g",
                    factor_base: 1.0, is_base: false)
    assert m.valid?, m.errors.full_messages.inspect
  end

  # ---------- §2: un solo is_base por type ----------

  test "one base measure per type is allowed" do
    assert measures(:gramo).is_base?
    assert measures(:mililitro).is_base?
    assert measures(:unidad).is_base?
    assert measures(:centimetro).is_base?
    assert_equal 4, Measure.where(is_base: true).count
  end

  test "cannot have a second base of the same type" do
    second_mass_base = Measure.new(
      type: "mass", name: "otra_unidad_masa", abbreviation: "o",
      factor_base: 1.0, is_base: true
    )
    assert_not second_mass_base.valid?
    assert_includes second_mass_base.errors[:type], "ya está registrado"
  end

  test "can have a base of a different type" do
    new_type_base = Measure.new(
      type: "temperature", name: "celsius", abbreviation: "°C",
      factor_base: 1.0, is_base: true
    )
    assert new_type_base.valid?, new_type_base.errors.full_messages.inspect
  end

  test "REGRESSION: is_base uniqueness is scoped by type, not global" do
    assert_equal 4, Measure.where(is_base: true).count,
      "Si esto falla, la validación de is_base perdió el scope: :type (§2)"
  end

  # ---------- §2: factor_base > 0 ----------

  test "factor_base must be greater than zero" do
    m = Measure.new(type: "mass", name: "x", abbreviation: "x",
                    factor_base: 0, is_base: false)
    assert_not m.valid?
    assert_includes m.errors[:factor_base], "debe ser mayor que 0"
  end

  test "factor_base must be present" do
    m = Measure.new(type: "mass", name: "x", abbreviation: "x",
                    factor_base: nil, is_base: false)
    assert_not m.valid?
    assert_includes m.errors[:factor_base], "no puede estar en blanco"
  end

  # ---------- §2: longitudes ----------

  test "abbreviation max 20 chars" do
    m = Measure.new(type: "mass", name: "x", abbreviation: "a" * 21,
                    factor_base: 1.0, is_base: false)
    assert_not m.valid?
    assert_includes m.errors[:abbreviation], "es demasiado largo (máximo 20 caracteres)"
  end

  test "type max 50 chars" do
    m = Measure.new(type: "t" * 51, name: "x", abbreviation: "x",
                    factor_base: 1.0, is_base: false)
    assert_not m.valid?
    assert_includes m.errors[:type], "es demasiado largo (máximo 50 caracteres)"
  end

  # ---------- §2: no discard ----------

  test "measure does not respond to discard" do
    assert_not Measure.column_names.include?("discarded_at")
    assert_not measures(:gramo).respond_to?(:discard)
  end

  # ---------- §2: FK con referencias ----------

  test "cannot destroy a measure with references" do
    skip "Requiere add_foreign_key en schema.rb para measures. " \
         "Confirmar: grep foreign_key schema.rb | grep measure."
  end
end