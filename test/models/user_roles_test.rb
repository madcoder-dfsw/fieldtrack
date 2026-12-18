require "test_helper"

class UserRolesTest < ActiveSupport::TestCase
  test "user has a valid role" do
    user = User.new(
      name: "Test Technician",
      email_address: "new-tech@example.com",
      password: "TestPassword123!",
      role: :technician
    )

    assert user.valid?
    assert user.technician?
  end

  test "invalid role is rejected" do
    user = User.new(
      name: "Test User",
      email_address: "invalid-role@example.com",
      password: "TestPassword123!",
      role: :administrator
    )

    assert_not user.valid?
    assert user.errors[:role].any?
  end

  test "name is required" do
    user = User.new(
      email_address: "missing-name@example.com",
      password: "TestPassword123!",
      role: :office
    )

    assert_not user.valid?
    assert user.errors[:name].any?
  end

  test "default role is technician" do
    assert User.new.technician?
  end
end
