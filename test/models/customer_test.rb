require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  setup do
    @customer = Customer.new(
      name: "John Smith",
      email: "john@example.com",
      phone: "519-555-0101",
      address: "123 Main Street, Kitchener"
    )
  end

  test "valid customer" do
    assert @customer.valid?
  end

  test "name is required" do
    @customer.name = nil
    assert_not @customer.valid?
  end

  test "phone is required" do
    @customer.phone = nil
    assert_not @customer.valid?
  end

  test "address is required" do
    @customer.address = nil
    assert_not @customer.valid?
  end

  test "email is optional" do
    @customer.email = nil
    assert @customer.valid?
  end

  test "invalid email is rejected" do
    @customer.email = "invalid-email"
    assert_not @customer.valid?
  end

  test "search matches name without case sensitivity" do
    @customer.save!

    assert_includes Customer.search("john"), @customer
    assert_not_includes Customer.search("unmatched"), @customer
  end

  test "search treats wildcard characters literally" do
    @customer.save!

    assert_not_includes Customer.search("%"), @customer
  end
end
