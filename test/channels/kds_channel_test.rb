# test/channels/kds_channel_test.rb
require "test_helper"

class KdsChannelTest < ActionCable::Channel::TestCase
  test "cocinero subscribes to the live kds stream" do
    stub_connection current_user: users(:cocinero)
    subscribe

    assert subscription.confirmed?
    assert_has_stream KdsChannel::STREAM
  end

  test "gerente (lectura del kds) can subscribe" do
    stub_connection current_user: users(:gerente)
    subscribe

    assert subscription.confirmed?
    assert_has_stream KdsChannel::STREAM
  end

  test "cajero is rejected" do
    stub_connection current_user: users(:cajero)
    subscribe

    assert subscription.rejected?
  end

  test "anonymous connection is rejected" do
    stub_connection current_user: nil
    subscribe

    assert subscription.rejected?
  end

  test "broadcast_refresh notifies the stream" do
    assert_broadcast_on(KdsChannel::STREAM, { event: "refresh" }) do
      KdsChannel.broadcast_refresh
    end
  end
end
