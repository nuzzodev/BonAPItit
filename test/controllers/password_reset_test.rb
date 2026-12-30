require "test_helper"
require "cgi"

class PasswordResetTest < ActionDispatch::IntegrationTest
  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "sends reset instructions and allows setting a new password" do
    user = users(:mesonero)

    assert_emails 1 do
      post user_password_path, params: { user: { email: user.email } }
    end
    assert_response :redirect

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ user.email ], mail.to

    token = extract_reset_token(mail)
    assert token.present?, "el correo de recuperación debe incluir el token"

    get edit_user_password_path(reset_password_token: token)
    assert_response :success
    assert_select "form[action=?]", user_password_path

    put user_password_path, params: {
      user: {
        reset_password_token: token,
        password: "nuevaclave123",
        password_confirmation: "nuevaclave123"
      }
    }
    assert_response :redirect

    user.reload
    assert user.valid_password?("nuevaclave123")
    assert_not user.valid_password?("password123")
  end

  test "rejects an invalid reset token without changing the password" do
    user = users(:mesonero)

    put user_password_path, params: {
      user: {
        reset_password_token: "token-invalido",
        password: "nuevaclave123",
        password_confirmation: "nuevaclave123"
      }
    }

    assert response.status.in?([ 200, 422 ])
    assert user.reload.valid_password?("password123")
    assert_not user.valid_password?("nuevaclave123")
  end

  test "does not send reset instructions to an unknown email" do
    assert_no_emails do
      post user_password_path, params: { user: { email: "noexiste@example.com" } }
    end

    assert response.status.in?([ 200, 422 ])
  end

  test "public account registration endpoints are disabled" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/users/edit", method: :get)
    end

    get "/users/sign_up"
    assert_response :not_found
  end

  private

  def extract_reset_token(mail)
    body = mail.multipart? ? (mail.text_part&.decoded || mail.html_part&.decoded).to_s : mail.body.decoded
    raw = body[/reset_password_token=([^"&\s]+)/, 1]
    raw.present? ? CGI.unescape(raw) : nil
  end
end
