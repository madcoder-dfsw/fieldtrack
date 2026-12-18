require "test_helper"

class JobStatusTest < ActiveSupport::TestCase
  setup do
    @office = create_user(:office)
    @owner = create_user(:owner)
    @technician = create_user(:technician)
    @job = create_job(technician: @technician)
  end

  test "a job moves through the workflow in order" do
    assert @job.transition_to("en_route", by: @technician)
    assert @job.transition_to("in_progress", by: @technician)
    assert @job.transition_to("completed", by: @technician, completion_notes: "Replaced the valve")

    @job.reload

    assert @job.completed?
    assert_equal "Replaced the valve", @job.completion_notes
  end

  test "steps cannot be skipped" do
    assert_not @job.transition_to("completed", by: @technician)
    assert @job.errors[:base].any?
    assert Job.find(@job.id).scheduled?
  end

  test "an unknown status is refused" do
    assert_not @job.transition_to("teleported", by: @technician)
    assert Job.find(@job.id).scheduled?
  end

  test "completed jobs are final" do
    @job.update!(status: "completed")

    Job.statuses.keys.each do |status|
      assert_not @job.transition_to(status, by: @office), "completed -> #{status} should be refused"
    end
  end

  test "cancelled jobs are final" do
    @job.update!(status: "cancelled")

    Job.statuses.keys.each do |status|
      assert_not @job.transition_to(status, by: @office), "cancelled -> #{status} should be refused"
    end
  end

  test "a job that has started cannot be cancelled" do
    @job.update!(status: "in_progress")

    assert_not @job.transition_to("cancelled", by: @office)
  end

  test "each change records who made it" do
    @job.transition_to("en_route", by: @technician)

    event = @job.status_events.last

    assert_equal "scheduled", event.from_status
    assert_equal "en_route", event.to_status
    assert_equal @technician, event.user
  end

  test "cancelling records the reason" do
    @job.transition_to("cancelled", by: @office, note: "Customer asked to rebook")

    assert_equal "Customer asked to rebook", @job.status_events.last.note
  end

  test "a refused change records nothing" do
    assert_no_difference "JobStatusEvent.count" do
      @job.transition_to("completed", by: @technician)
    end
  end

  # Two people open the same job; one acts, then the other presses the same
  # button on a page that is now out of date.
  test "an out-of-date copy cannot repeat a change that already happened" do
    stale_copy = Job.find(@job.id)

    assert @job.transition_to("en_route", by: @technician)
    assert_not stale_copy.transition_to("en_route", by: @office)

    assert_equal 1, @job.status_events.where(to_status: "en_route").count
  end

  test "completion notes that are too long are refused and nothing changes" do
    @job.update!(status: "in_progress")

    assert_no_difference "JobStatusEvent.count" do
      assert_not @job.transition_to("completed", by: @technician, completion_notes: "x" * 2001)
    end

    assert Job.find(@job.id).in_progress?

    # The same record is left clean, so a corrected attempt goes through.
    assert @job.in_progress?
    assert @job.transition_to("completed", by: @technician, completion_notes: "Fits now")
  end

  test "office staff can make any valid move" do
    assert_equal %w[en_route cancelled], @job.statuses_available_to(@office)
  end

  test "a technician can only work their own job forward" do
    assert_equal %w[en_route], @job.statuses_available_to(@technician)
    assert_empty @job.statuses_available_to(create_user(:technician))
  end

  test "the owner cannot change a job" do
    assert_empty @job.statuses_available_to(@owner)
  end

  test "nobody can change a finished job" do
    @job.update!(status: "completed")

    assert_empty @job.statuses_available_to(@office)
    assert_empty @job.statuses_available_to(@technician)
  end

  test "booking a job records the first history entry" do
    job = Job.new(
      title: "New booking",
      customer: create_customer,
      technician: @technician,
      scheduled_start: 2.days.from_now,
      scheduled_end: 2.days.from_now + 1.hour
    )

    assert job.save_booking(by: @office)

    event = job.status_events.first

    assert event.booking?
    assert_equal "scheduled", event.to_status
    assert_equal @office, event.user
  end

  test "editing a booking does not add a history entry" do
    assert_no_difference "JobStatusEvent.count" do
      @job.title = "Renamed"
      assert @job.save_booking(by: @office)
    end
  end

  test "an invalid booking is not saved" do
    job = Job.new(title: "", technician: @technician)

    assert_no_difference [ "Job.count", "JobStatusEvent.count" ] do
      assert_not job.save_booking(by: @office)
    end
  end

  test "a job running past its start time is late to start" do
    travel_to @job.scheduled_start + 10.minutes do
      assert @job.late_to_start?
      assert_not @job.overdue?
      assert_includes Job.needing_attention, @job
    end
  end

  test "an unfinished job past its end time is overdue" do
    travel_to @job.scheduled_end + 10.minutes do
      assert @job.overdue?
      assert_includes Job.overdue, @job
      assert_includes Job.needing_attention, @job
    end
  end

  test "finished and future jobs do not need attention" do
    future = @job
    done = create_job(technician: create_user(:technician), status: "completed")

    travel_to future.scheduled_start - 1.hour do
      assert_empty Job.needing_attention
    end

    travel_to done.scheduled_end + 1.day do
      assert_not_includes Job.needing_attention, done
    end
  end
end
