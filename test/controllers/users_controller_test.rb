# test/controllers/users_controller_test.rb
require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  # Regresión: POST /users lo capturaba Devise::RegistrationsController
  # (require_no_authentication) y redirigía al root sin crear el usuario.
  test "admin creates a user from the admin form" do
    sign_in users(:admin)

    assert_difference "User.count", 1 do
      post users_path, params: {
        user: {
          name: "Joel Pérez",
          username: "joelperez",
          email: "joel.perez@example.com",
          role_id: roles(:cajero).id,
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    created = User.find_by(username: "joelperez")
    assert_not_nil created, "el usuario debe crearse desde UsersController#create"
    assert_equal roles(:cajero), created.role
    assert created.valid_password?("password123")
    assert_redirected_to users_path
    assert_equal "Usuario creado correctamente.", flash[:notice]
  end

  test "admin sees validation errors instead of a redirect" do
    sign_in users(:admin)

    assert_no_difference "User.count" do
      post users_path, params: {
        user: { name: "", username: "", email: "", role_id: "" }
      }
    end

    assert_response :unprocessable_entity
  end

  test "cajero cannot create users" do
    sign_in users(:cajero)

    assert_no_difference "User.count" do
      post users_path, params: {
        user: {
          name: "Intruso",
          username: "intruso",
          email: "intruso@example.com",
          role_id: roles(:administrador).id,
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_redirected_to root_path
  end

  # El registro público está deshabilitado.
  test "sign up route does not exist" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/users/sign_up", method: :get)
    end

    sign_in users(:admin)
    get "/users/sign_up"
    assert_response :not_found
  end

  test "login page does not offer public sign up" do
    get new_user_session_path

    assert_response :success
    assert_select "a", text: /Crear cuenta/i, count: 0
  end
end
