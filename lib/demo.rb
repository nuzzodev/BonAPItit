# lib/demo.rb
# Configuración central del modo demostración.
#
# Se activa con la variable de entorno DEMO_MODE=true. En ese modo la app:
#   - crea/actualiza cuentas demo (incluida la de Administrador) sin borrar
#     datos existentes (Demo::Seed),
#   - restaura los datos de demo cada 3 días (Demo::Cleanup + job recurrente),
#   - muestra las credenciales de prueba en la pantalla de inicio de sesión.
module Demo
  ENV_KEY = "DEMO_MODE".freeze
  PASSWORD = "password123".freeze
  CLEANUP_INTERVAL = 3.days

  INITIALIZED_KEY = "demo_initialized_at".freeze
  LAST_CLEANUP_KEY = "demo_last_cleanup_at".freeze

  # Clave para pg_advisory_xact_lock: evita que dos procesos siembren/limpien a la vez.
  LOCK_KEY = 4_204_204

  ACCOUNTS = [
    { role: "Administrador", name: "Administrador Demo", username: "demo_admin",     email: "demo-admin@bonapitit.local" },
    { role: "Gerente",       name: "Gerente Demo",       username: "demo_gerente",   email: "demo-gerente@bonapitit.local" },
    { role: "Cajero",        name: "Cajero Demo",        username: "demo_cajero",    email: "demo-cajero@bonapitit.local" },
    { role: "Cocinero",      name: "Cocinero Demo",      username: "demo_cocinero",  email: "demo-cocinero@bonapitit.local" },
    { role: "Mesonero",      name: "Mesonero Demo",      username: "demo_mesonero",  email: "demo-mesonero@bonapitit.local" }
  ].freeze

  def self.enabled?
    ActiveModel::Type::Boolean.new.cast(ENV[ENV_KEY]) == true
  end

  # Toma el lock dentro de la transacción actual. Es reentrante en PostgreSQL,
  # así que Seed y Cleanup pueden llamarlo aunque estén anidados.
  def self.lock!
    ActiveRecord::Base.connection.execute("SELECT pg_advisory_xact_lock(#{LOCK_KEY})")
  end
end
