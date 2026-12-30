require "test_helper"

class Demo::MaintenanceTest < ActiveSupport::TestCase
  test "seeds on first run and cleans up after three days" do
    with_env("DEMO_MODE" => "true") do
      Demo::Maintenance.ensure_ready!
      assert User.exists?(email: "demo-admin@bonapitit.local")

      visitor = Customer.create!(
        document_number: "V-98888888",
        full_name: "Cliente Temporal",
        phone: "0414-9888888"
      )

      Demo::Maintenance.ensure_ready!
      assert Customer.exists?(visitor.id), "no debe limpiar antes de los 3 días"

      Setting.find_by!(key: Demo::LAST_CLEANUP_KEY).update!(value: 4.days.ago.iso8601)

      Demo::Maintenance.ensure_ready!
      assert_not Customer.exists?(visitor.id)
      assert User.exists?(email: "demo-admin@bonapitit.local")
      assert Time.zone.parse(Setting.find_by!(key: Demo::LAST_CLEANUP_KEY).value) > 1.minute.ago
    end
  end

  test "does nothing when demo mode is off" do
    with_env("DEMO_MODE" => nil) do
      Demo::Maintenance.ensure_ready!
      assert_nil Setting.find_by(key: Demo::LAST_CLEANUP_KEY)
      assert_nil User.find_by(email: "demo-admin@bonapitit.local")
    end
  end
end
