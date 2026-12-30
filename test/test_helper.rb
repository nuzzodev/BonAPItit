# test/test_helper.rb
ENV["RAILS_ENV"] ||= "test"
# Los tests asumen modo demo desactivado por defecto (aunque el .env local tenga
# DEMO_MODE=true); los tests de demo lo activan explícitamente con with_env.
ENV["DEMO_MODE"] = "false"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  # Windows no soporta fork() para paralelización. Forzamos 1 worker
  # en Windows; en Linux/macOS se puede dejar :number_of_processors.
  if Gem.win_platform?
    parallelize(workers: 1)
  else
    parallelize(workers: :number_of_processors)
  end
  fixtures :all

  # Ejecuta el bloque con variables de entorno temporales y las restaura al final.
  def with_env(overrides)
    previous = overrides.keys.index_with { |key| ENV[key] }
    overrides.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
    yield
  ensure
    previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
end
