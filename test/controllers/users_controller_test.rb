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

  test "anonymous users cannot create accounts" do
    assert_no_difference "User.count" do
      post users_path, params: {
        user: {
          name: "Anónimo",
          username: "anonimo",
          email: "anonimo@example.com",
          role_id: roles(:administrador).id,
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_redirected_to new_user_session_path
  end

  test "gerente cannot escalate own role to Administrador" do
    gerente = users(:gerente)
    sign_in gerente

    patch user_path(gerente), params: { user: { role_id: roles(:administrador).id } }

    assert_redirected_to root_path
    assert_equal "Gerente", gerente.reload.role.name
  end

  test "gerente cannot edit or take over an Administrador account" do
    admin = users(:admin)
    sign_in users(:gerente)

    patch user_path(admin), params: {
      user: {
        name: "Secuestrado",
        email: "secuestrado@example.com",
        password: "hacked123",
        password_confirmation: "hacked123",
        role_id: roles(:administrador).id
      }
    }

    assert_redirected_to root_path
    admin.reload
    assert_equal "admin@example.com", admin.email
    assert_equal "Administrador", admin.name
    assert admin.valid_password?("password123")
  end

  test "gerente cannot create an Administrador" do
    sign_in users(:gerente)

    assert_no_difference "User.count" do
      post users_path, params: {
        user: {
          name: "Nuevo Admin",
          username: "nuevo_admin",
          email: "nuevo.admin@example.com",
          role_id: roles(:administrador).id,
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_redirected_to root_path
  end

  test "gerente sees users read-only" do
    sign_in users(:gerente)

    get users_path
    assert_response :success
    assert_select "a[href=?]", new_user_path, count: 0
    assert_select "a[href=?]", edit_user_path(users(:mesonero)), count: 0
    assert_select "form[action=?]", user_path(users(:mesonero)), count: 0
    assert_includes response.body, "solo lectura"

    get user_path(users(:mesonero))
    assert_response :success
    assert_select "a[href=?]", edit_user_path(users(:mesonero)), count: 0
    assert_includes response.body, "solo lectura"
  end

  test "admin cannot remove the Administrador role from the last kept administrator" do
    admin = users(:admin)
    sign_in admin

    patch user_path(admin), params: { user: { role_id: roles(:cajero).id } }

    assert_redirected_to users_path
    assert_equal "No se puede quitar el rol de Administrador al último administrador.", flash[:alert]
    assert_equal "Administrador", admin.reload.role.name
  end

  test "admin can update the last administrator without changing the role" do
    admin = users(:admin)
    sign_in admin

    patch user_path(admin), params: {
      user: { name: "Administrador Principal", role_id: roles(:administrador).id }
    }

    assert_redirected_to users_path
    assert_equal "Administrador Principal", admin.reload.name
    assert_equal "Administrador", admin.role.name
  end

  test "admin can change roles of other users" do
    gerente = users(:gerente)
    sign_in users(:admin)

    patch user_path(gerente), params: { user: { role_id: roles(:cajero).id } }

    assert_redirected_to users_path
    assert_equal "Cajero", gerente.reload.role.name
  end

  test "admin can demote an administrator when another kept administrator exists" do
    admin = users(:admin)
    sign_in admin

    # Primero se promueve al gerente para que existan dos administradores.
    patch user_path(users(:gerente)), params: { user: { role_id: roles(:administrador).id } }
    assert_redirected_to users_path

    patch user_path(admin), params: { user: { role_id: roles(:cajero).id } }

    assert_redirected_to users_path
    assert_equal "Cajero", admin.reload.role.name
  end
end
