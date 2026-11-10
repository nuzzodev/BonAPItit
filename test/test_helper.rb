# test/test_helper.rb
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  parallelize(workers: :number_of_processors)
  fixtures :all
end

# Devise helpers para integration tests
class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
end