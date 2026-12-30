# test/models/ability_test.rb
require "test_helper"

class AbilityTest < ActiveSupport::TestCase
  def ability_for(role_name)
    Ability.new(users(role_name.downcase.to_sym))
  end

  # ---------- §19 / §21: approve/reject Waste ----------

  test "Administrador can approve and reject Waste" do
    a = ability_for("Admin")
    assert a.can?(:approve, Waste)
    assert a.can?(:reject, Waste)
  end

  test "Gerente can approve and reject Waste" do
    a = ability_for("Gerente")
    assert a.can?(:approve, Waste)
    assert a.can?(:reject, Waste)
  end

  test "Cajero cannot approve or reject Waste" do
    a = ability_for("Cajero")
    assert_not a.can?(:approve, Waste)
    assert_not a.can?(:reject, Waste)
    assert a.can?(:create, Waste)
  end

  test "Cocinero cannot approve or reject Waste" do
    a = ability_for("Cocinero")
    assert_not a.can?(:approve, Waste)
    assert_not a.can?(:reject, Waste)
    assert a.can?(:create, Waste)
  end

  test "Mesonero cannot approve, reject or create Waste" do
    a = ability_for("Mesonero")
    assert_not a.can?(:approve, Waste)
    assert_not a.can?(:reject, Waste)
    assert_not a.can?(:create, Waste)
  end

  # ---------- §11: Order / OrderDetail ----------

  test "Cocinero can start_preparation and mark_ready OrderDetail" do
    a = ability_for("Cocinero")
    assert a.can?(:start_preparation, OrderDetail)
    assert a.can?(:mark_ready, OrderDetail)
  end

  test "Cajero can create and pay Order" do
    a = ability_for("Cajero")
    assert a.can?(:create, Order)
    assert a.can?(:create, Payment)
  end

  # ---------- §21: manage all ----------

  test "Administrador can manage all" do
    a = ability_for("Admin")
    assert a.can?(:manage, Ingredient)
    assert a.can?(:manage, Order)
    assert a.can?(:manage, User)
    assert a.can?(:manage, Waste)
  end

  test "Gerente can only read users and cannot manage them" do
    a = ability_for("Gerente")
    assert a.can?(:read, User)
    assert_not a.can?(:create, User)
    assert_not a.can?(:update, User)
    assert_not a.can?(:destroy, User)
    assert a.can?(:manage, Setting)
  end
end
