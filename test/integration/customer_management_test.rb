require "test_helper"

class CustomerManagementTest < ActionDispatch::IntegrationTest
  setup do
    @office = create_user(:office)
    @technician = create_user(:technician)
    @owner = create_user(:owner)

    @customer = Customer.create!(
      name: "John Smith",
      phone: "519-555-0101",
      address: "123 Main Street"
    )
  end

  test "office can view customer directory" do
    login_as(@office)

    get customers_path

    assert_response :success
    assert_includes response.body, @customer.name
  end

  test "office can create customer" do
    login_as(@office)

    assert_difference "Customer.count", 1 do
      post customers_path, params: {
        customer: {
          name: "Jane Wilson",
          phone: "519-555-0102",
          address: "456 King Street"
        }
      }
    end

    assert_redirected_to customer_path(Customer.last)
  end

  test "invalid customer creation is rejected" do
    login_as(@office)

    assert_no_difference "Customer.count" do
      post customers_path, params: {
        customer: { name: "" }
      }
    end

    assert_response 422
  end

  test "office can update customer" do
    login_as(@office)

    patch customer_path(@customer), params: {
      customer: { name: "John Wilson" }
    }

    assert_redirected_to customer_path(@customer)
    assert_equal "John Wilson", @customer.reload.name
  end

  test "technician cannot access customer directory" do
    login_as(@technician)

    get customers_path

    assert_response :forbidden
  end

  test "technician cannot modify a customer" do
    login_as(@technician)

    patch customer_path(@customer), params: {
      customer: { name: "Unauthorized edit" }
    }

    assert_response :forbidden
    assert_equal "John Smith", @customer.reload.name
  end

  test "owner cannot create customer" do
    login_as(@owner)

    post customers_path, params: {
      customer: {
        name: "New Customer",
        phone: "519-555-0103",
        address: "789 Main Street"
      }
    }

    assert_response :forbidden
  end

  test "unauthenticated users cannot access customers" do
    get customers_path

    assert_redirected_to new_session_path
  end

  test "customer page lists the customer's jobs" do
    login_as(@office)

    Job.create!(
      title: "Boiler service",
      customer: @customer,
      technician: @technician,
      scheduled_start: 1.day.from_now,
      scheduled_end: 1.day.from_now + 1.hour
    )

    get customer_path(@customer)

    assert_response :success
    assert_includes response.body, "Boiler service"
  end

  test "adding a customer from the booking form returns to booking" do
    login_as(@office)

    post customers_path, params: {
      then: "book",
      customer: {
        name: "Jane Wilson",
        phone: "519-555-0102",
        address: "456 King Street"
      }
    }

    assert_redirected_to new_job_path(customer_id: Customer.find_by!(name: "Jane Wilson").id)
  end

  test "owner can view customers but not change them" do
    login_as(@owner)

    get customers_path
    assert_response :success

    get customer_path(@customer)
    assert_response :success

    get edit_customer_path(@customer)
    assert_response :forbidden

    patch customer_path(@customer), params: {
      customer: { name: "Unauthorized edit" }
    }

    assert_response :forbidden
    assert_equal "John Smith", @customer.reload.name
  end

  private

  def create_user(role)
    User.create!(
      name: "Test #{role}",
      email_address: "customer-test-#{role}@example.com",
      password: "TestPassword123!",
      role: role
    )
  end

  def login_as(user)
    post session_path, params: {
      email_address: user.email_address,
      password: "TestPassword123!"
    }

    assert_response :redirect
  end
end
