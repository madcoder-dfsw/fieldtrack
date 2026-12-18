require "test_helper"

class RoleAccessTest < ActionDispatch::IntegrationTest
  setup do
    @password = "TestPassword123!"

    @office = create_user("office")
    @technician = create_user("technician")
    @owner = create_user("owner")
  end

  test "unauthenticated users are redirected to login" do
    get root_path

    assert_redirected_to new_session_path
  end

  test "office user is redirected to office dashboard" do
    login_as(@office)

    get root_path
    assert_redirected_to office_dashboard_path

    follow_redirect!
    assert_response :success
  end

  test "technician is redirected to technician dashboard" do
    login_as(@technician)

    get root_path
    assert_redirected_to technician_dashboard_path

    follow_redirect!
    assert_response :success
  end

  test "owner is redirected to owner dashboard" do
    login_as(@owner)

    get root_path
    assert_redirected_to owner_dashboard_path

    follow_redirect!
    assert_response :success
  end

  test "technician cannot access office or owner dashboard" do
    login_as(@technician)

    get office_dashboard_path
    assert_response :forbidden

    get owner_dashboard_path
    assert_response :forbidden
  end

  test "office cannot access technician or owner dashboard" do
    login_as(@office)

    get technician_dashboard_path
    assert_response :forbidden

    get owner_dashboard_path
    assert_response :forbidden
  end

  test "owner cannot access office or technician dashboard" do
    login_as(@owner)

    get office_dashboard_path
    assert_response :forbidden

    get technician_dashboard_path
    assert_response :forbidden
  end

  test "invalid password does not authenticate user" do
    post session_path, params: {
      email_address: @office.email_address,
      password: "incorrect-password"
    }

    get root_path
    assert_redirected_to new_session_path
  end

  test "logout removes authenticated access" do
    login_as(@office)

    delete session_path
    assert_response :redirect

    get root_path
    assert_redirected_to new_session_path
  end

  private

  def create_user(role)
    User.create!(
      name: "Test #{role.humanize}",
      email_address: "role-test-#{role}@example.com",
      password: @password,
      role: role
    )
  end

  def login_as(user)
    post session_path, params: {
      email_address: user.email_address,
      password: @password
    }

    assert_response :redirect
  end
end
