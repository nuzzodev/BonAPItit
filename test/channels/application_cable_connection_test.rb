# test/channels/application_cable_connection_test.rb
require "test_helper"

class ApplicationCableConnectionTest < ActionCable::Connection::TestCase
  tests ApplicationCable::Connection

  # Warden solo lo usamos para resolver `env["warden"].user`; un doble
  # simple evita montar toda la pila de Devise en un test de conexión.
  WardenStub = Struct.new(:user)

  test "connects a signed in user" do
    user = users(:cocinero)
    connect env: { "warden" => WardenStub.new(user) }

    assert_equal user, connection.current_user
  end

  test "rejects connections without a session" do
    assert_reject_connection do
      connect env: { "warden" => WardenStub.new(nil) }
    end
  end

  test "rejects discarded users" do
    assert_reject_connection do
      connect env: { "warden" => WardenStub.new(users(:descartado)) }
    end
  end
end
