require "test_helper"

class DemoRestrictionsTest < ActionDispatch::IntegrationTest
  USER_BLOCKED_MESSAGE = "Modo demo: la gestión de usuarios está bloqueada. Las cuentas son de solo lectura.".freeze
  SETTINGS_BLOCKED_MESSAGE = "Modo demo: no se pueden modificar el nombre del restaurante ni la tasa de impuesto.".freeze

  setup do
    @admin = users(:admin)
  end

  def with_demo(&block)
    with_env("DEMO_MODE" => "true") do
      Demo::Seed.call
      sign_in @admin
      block.call
    end
  end

  test "demo blocks creating users" do
    with_demo do
      assert_no_difference "User.count" do
        post users_path, params: {
          user: {
            name: "Visitante",
            username: "visitante",
            email: "visitante@example.com",
            role_id: roles(:cajero).id,
            password: "password123",
            password_confirmation: "password123"
          }
        }
      end

      assert_redirected_to users_path
      assert_equal USER_BLOCKED_MESSAGE, flash[:alert]
    end
  end

  test "demo blocks editing and updating users" do
    with_demo do
      target = users(:mesonero)

      get edit_user_path(target)
      assert_redirected_to users_path
      assert_equal USER_BLOCKED_MESSAGE, flash[:alert]

      assert_no_changes -> { target.reload.name } do
        patch user_path(target), params: { user: { name: "Nombre cambiado" } }
      end
      assert_redirected_to users_path
      assert_equal USER_BLOCKED_MESSAGE, flash[:alert]
    end
  end

  test "demo blocks discarding and restoring users" do
    with_demo do
      active = users(:mesonero)
      delete user_path(active)
      assert_redirected_to users_path
      assert_not active.reload.discarded?

      discarded = users(:descartado)
      patch restore_user_path(discarded)
      assert_redirected_to users_path
      assert discarded.reload.discarded?
      assert_equal USER_BLOCKED_MESSAGE, flash[:alert]
    end
  end

  test "demo hides user management actions in views" do
    with_demo do
      get users_path
      assert_response :success
      assert_select "a[href=?]", new_user_path, count: 0
      assert_select "a[href=?]", edit_user_path(users(:mesonero)), count: 0
      assert_select "a[href=?]", restore_user_path(users(:descartado)), count: 0
      assert_select "form[action=?]", user_path(users(:mesonero)), count: 0
      assert_includes response.body, "las cuentas son de solo lectura"

      get user_path(users(:mesonero))
      assert_response :success
      assert_select "a[href=?]", edit_user_path(users(:mesonero)), count: 0
      assert_includes response.body, "este usuario es de solo lectura"

      get new_user_path
      assert_redirected_to users_path
    end
  end

  test "demo blocks changing restaurant name and tax rate" do
    with_demo do
      original_name = Setting.restaurant_name
      original_tax_rate = Setting.tax_rate

      patch settings_path, params: { restaurant_name: "Otro nombre", tax_rate: "0.5" }

      assert_redirected_to edit_settings_path
      assert_equal SETTINGS_BLOCKED_MESSAGE, flash[:alert]
      assert_equal original_name, Setting.restaurant_name
      assert_equal original_tax_rate, Setting.tax_rate
    end
  end

  test "demo shows restaurant name and tax rate as locked but allows changing theme" do
    with_demo do
      get edit_settings_path
      assert_response :success
      assert_select "input[name='restaurant_name'][readonly]", count: 1
      assert_select "input[name='tax_rate'][readonly]", count: 1
      assert_select "input[type='submit'][value='Guardar ajustes']", count: 0
      assert_includes response.body, "están bloqueados"

      patch settings_path, params: { theme: "navidad" }
      assert_redirected_to edit_settings_path
      assert_equal "navidad", Setting["theme"]
    end
  end
end
