ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/factory_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include FactoryHelper
  end
end

class ActionDispatch::IntegrationTest
  # Signs in through the real sign-in form.
  def log_in(user)
    post session_path, params: {
      email_address: user.email_address,
      password: FactoryHelper::PASSWORD
    }

    assert_response :redirect
  end
end
