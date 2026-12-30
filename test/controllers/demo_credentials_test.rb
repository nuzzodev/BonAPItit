require "test_helper"

class DemoCredentialsTest < ActionDispatch::IntegrationTest
  test "shows test credentials on login page when demo mode is active" do
    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call
      get new_user_session_path

      assert_response :success
      assert_select "[data-demo-credentials]"
      Demo::ACCOUNTS.each do |account|
        assert_includes response.body, account[:email]
      end
      assert_includes response.body, Demo::PASSWORD
      assert_select "form[action=?]", user_session_path
    end
  end

  test "hides test credentials when demo mode is disabled" do
    with_env("DEMO_MODE" => nil) do
      get new_user_session_path

      assert_response :success
      assert_select "[data-demo-credentials]", count: 0
      assert_not_includes response.body, "demo-admin@bonapitit.local"
    end
  end

  test "demo admin can sign in with the published credentials" do
    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call
      post user_session_path, params: { user: { email: "demo-admin@bonapitit.local", password: Demo::PASSWORD } }

      assert_response :redirect
      follow_redirect! # root -> dashboard
      assert_response :redirect
      follow_redirect!
      assert_response :success
      assert_select ".app-shell"
    end
  end
end
