# test/test_helper.rb
ENV["RAILS_ENV"] ||= "test"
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
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
end