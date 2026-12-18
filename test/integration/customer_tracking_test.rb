require "test_helper"

# The public page a customer opens from a link, without signing in.
class CustomerTrackingTest < ActionDispatch::IntegrationTest
  setup do
    @technician = create_user(:technician, name: "Alex Morgan")
    @customer = create_customer(
      name: "Priya Patel",
      phone: "519-555-0177",
      address: "78 Erb Street East",
      notes: "Gate code 4411"
    )
    @job = create_job(
      technician: @technician,
      customer: @customer,
      title: "Furnace tune-up",
      description: "Internal: check warranty status"
    )
  end

  test "anyone with the link can see the appointment without signing in" do
    get tracking_path(@job.tracking_token)

    assert_response :success
    assert_select "h1", "Your appointment is booked"
    assert_includes response.body, "Furnace tune-up"
    assert_includes response.body, @job.scheduled_start.strftime("%A, %B %-d, %Y")
  end

  test "the page follows the job as the technician updates it" do
    @job.transition_to("en_route", by: @technician)
    get tracking_path(@job.tracking_token)
    assert_select "h1", "Your technician is on the way"
    assert_select ".steps__item--current", "On the way"

    @job.transition_to("in_progress", by: @technician)
    get tracking_path(@job.tracking_token)
    assert_select "h1", "Work is in progress"

    @job.transition_to("completed", by: @technician, completion_notes: "Internal completion note")
    get tracking_path(@job.tracking_token)
    assert_select "h1", "Your job is complete"
    assert_not_includes response.body, "Internal completion note"
  end

  test "a cancelled job says so and offers the office number" do
    @job.transition_to("cancelled", by: create_user(:office), note: "Internal cancellation reason")

    get tracking_path(@job.tracking_token)

    assert_select "h1", "This appointment was cancelled"
    assert_includes response.body, Rails.configuration.x.business_phone
    assert_not_includes response.body, "Internal cancellation reason"
  end

  test "the page shows nothing internal" do
    get tracking_path(@job.tracking_token)

    assert_not_includes response.body, "Gate code 4411"
    assert_not_includes response.body, "519-555-0177"
    assert_not_includes response.body, "78 Erb Street East"
    assert_not_includes response.body, "Alex Morgan"
    assert_not_includes response.body, "Internal: check warranty status"
  end

  test "the page keeps polling only while the job is open" do
    get tracking_path(@job.tracking_token)
    assert_select "[data-controller=refresh]"

    @job.update!(status: "completed")
    get tracking_path(@job.tracking_token)
    assert_select "[data-controller=refresh]", count: 0
  end

  test "the link is kept out of caches, search engines and referrers" do
    get tracking_path(@job.tracking_token)

    assert_includes response.headers["Cache-Control"], "no-store"
    assert_equal "no-referrer", response.headers["Referrer-Policy"]
    assert_includes response.headers["X-Robots-Tag"], "noindex"
  end

  test "a made-up link shows a not-available page" do
    get tracking_path("nonsense")

    assert_response :not_found
    assert_select "h1", /available/
    assert_not_includes response.body, "Furnace tune-up"
  end

  test "a job id is not a valid link" do
    get tracking_path(@job.id)

    assert_response :not_found
  end

  test "a link pasted with trailing punctuation shows the not-available page" do
    get "#{tracking_path(@job.tracking_token)}."

    assert_response :not_found
    assert_select "h1", /available/
  end

  test "the link stops working 30 days after the appointment" do
    token = @job.tracking_token

    travel_to @job.scheduled_end + 31.days do
      get tracking_path(token)

      assert_response :not_found
    end
  end

  test "office staff get the tracking link on the job page" do
    log_in create_user(:office)

    get job_path(@job)

    assert_includes response.body, "Customer tracking link"
    assert_includes response.body, tracking_path(@job.tracking_token)
  end
end
