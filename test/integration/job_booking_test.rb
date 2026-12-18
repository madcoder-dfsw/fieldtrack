require "test_helper"

class JobBookingTest < ActionDispatch::IntegrationTest
  setup do
    @office = create_user(:office)
    @technician = create_user(:technician)
    @owner = create_user(:owner)

    @customer = Customer.create!(
      name: "John Smith",
      phone: "519-555-0101",
      address: "123 Main Street"
    )

    @start = 1.day.from_now.change(hour: 9, min: 0, sec: 0)

    @job_attributes = {
      title: "Heating repair",
      customer_id: @customer.id,
      technician_id: @technician.id,
      scheduled_start: @start,
      scheduled_end: @start + 1.hour
    }
  end

  test "office can view job list" do
    login_as(@office)

    get jobs_path

    assert_response :success
  end

  test "office can book a job" do
    login_as(@office)

    assert_difference "Job.count", 1 do
      post jobs_path, params: { job: @job_attributes }
    end

    job = Job.find_by!(title: "Heating repair")

    assert_equal @technician, job.technician
    assert_equal @customer, job.customer
    assert job.scheduled?
    assert_redirected_to job_path(job)
  end

  test "office can edit a scheduled job" do
    login_as(@office)

    job = Job.create!(@job_attributes)

    patch job_path(job), params: {
      job: { title: "Updated heating repair" }
    }

    assert_redirected_to job_path(job)
    assert_equal "Updated heating repair", job.reload.title
  end

  test "invalid scheduling range is rejected" do
    login_as(@office)

    assert_no_difference "Job.count" do
      post jobs_path, params: {
        job: @job_attributes.merge(scheduled_end: @start)
      }
    end

    assert_response 422
  end

  test "non-technician assignment is rejected" do
    login_as(@office)

    assert_no_difference "Job.count" do
      post jobs_path, params: {
        job: @job_attributes.merge(technician_id: @owner.id)
      }
    end

    assert_response 422
  end

  test "booking cannot bypass the status workflow" do
    login_as(@office)

    post jobs_path, params: {
      job: @job_attributes.merge(status: "completed")
    }

    assert Job.find_by!(title: "Heating repair").scheduled?
  end

  test "technician cannot create bookings" do
    login_as(@technician)

    assert_no_difference "Job.count" do
      post jobs_path, params: { job: @job_attributes }
    end

    assert_response :forbidden
  end

  test "owner cannot modify bookings" do
    login_as(@owner)

    job = Job.create!(@job_attributes)

    patch job_path(job), params: {
      job: { title: "Unauthorized update" }
    }

    assert_response :forbidden
    assert_equal "Heating repair", job.reload.title
  end

  test "unauthenticated users cannot access jobs" do
    get jobs_path

    assert_redirected_to new_session_path
  end

  private

  def create_user(role)
    User.create!(
      name: "Test #{role}",
      email_address: "booking-test-#{role}@example.com",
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
