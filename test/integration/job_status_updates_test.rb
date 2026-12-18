require "test_helper"

class JobStatusUpdatesTest < ActionDispatch::IntegrationTest
  setup do
    @office = create_user(:office)
    @owner = create_user(:owner)
    @technician = create_user(:technician)
    @other_technician = create_user(:technician)
    @job = create_job(technician: @technician)
  end

  test "a technician works their job through to completion" do
    log_in @technician

    patch job_status_path(@job), params: { status: "en_route" }
    assert_redirected_to job_path(@job)
    assert @job.reload.en_route?

    patch job_status_path(@job), params: { status: "in_progress" }
    assert @job.reload.in_progress?

    patch job_status_path(@job), params: { status: "completed", completion_notes: "Replaced the filter" }
    assert @job.reload.completed?
    assert_equal "Replaced the filter", @job.completion_notes

    assert_equal %w[en_route in_progress completed], @job.status_events.map(&:to_status)
    assert_equal [ @technician ], @job.status_events.map(&:user).uniq
  end

  test "a technician cannot update another technician's job" do
    log_in @other_technician

    patch job_status_path(@job), params: { status: "en_route" }

    assert_response :not_found
    assert @job.reload.scheduled?
  end

  test "a technician cannot cancel a job" do
    log_in @technician

    patch job_status_path(@job), params: { status: "cancelled" }

    assert_response :forbidden
    assert @job.reload.scheduled?
  end

  test "office can cancel a scheduled job and record why" do
    log_in @office

    patch job_status_path(@job), params: { status: "cancelled", note: "Customer asked to rebook" }

    assert_redirected_to job_path(@job)
    assert @job.reload.cancelled?

    event = @job.status_events.last

    assert_equal @office, event.user
    assert_equal "Customer asked to rebook", event.note
  end

  test "office can update a job on the technician's behalf" do
    log_in @office

    patch job_status_path(@job), params: { status: "en_route" }

    assert @job.reload.en_route?
    assert_equal @office, @job.status_events.last.user
  end

  test "office cannot cancel a job that is in progress" do
    @job.update!(status: "in_progress")
    log_in @office

    patch job_status_path(@job), params: { status: "cancelled" }

    assert_redirected_to job_path(@job)
    assert @job.reload.in_progress?
  end

  test "the owner cannot change a job" do
    log_in @owner

    patch job_status_path(@job), params: { status: "en_route" }

    assert_response :forbidden
    assert @job.reload.scheduled?
  end

  test "a status that does not exist is refused" do
    log_in @office

    patch job_status_path(@job), params: { status: "teleported" }

    assert_response :forbidden
    assert @job.reload.scheduled?
  end

  test "a change that is no longer possible is refused with an explanation" do
    @job.update!(status: "completed")
    log_in @technician

    patch job_status_path(@job), params: { status: "en_route" }

    assert_redirected_to job_path(@job)
    follow_redirect!

    assert_select ".flash--alert", /cannot be changed/
    assert @job.reload.completed?
  end

  test "signed-out visitors are sent to sign in" do
    patch job_status_path(@job), params: { status: "en_route" }

    assert_redirected_to new_session_path
    assert @job.reload.scheduled?
  end
end
