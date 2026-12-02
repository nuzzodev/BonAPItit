# app/channels/application_cable/connection.rb
module ApplicationCable
  # Autentica la conexión con la misma sesión de Devise/Warden que usa la app.
  # Sin sesión válida no se establece el WebSocket.
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
    end

    private

    def find_verified_user
      user = env["warden"]&.user

      reject_unauthorized_connection if user.nil?
      reject_unauthorized_connection if user.respond_to?(:discarded?) && user.discarded?

      user
    end
  end
end
