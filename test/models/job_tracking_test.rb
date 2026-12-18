require "test_helper"

class JobTrackingTest < ActiveSupport::TestCase
  setup do
    @job = create_job(technician: create_user(:technician))
  end

  test "a tracking token finds its job" do
    assert_equal @job, Job.find_by_tracking_token(@job.tracking_token)
  end

  test "a token signed for another purpose is not accepted" do
    other_token = @job.signed_id(purpose: :something_else)

    assert_nil Job.find_by_tracking_token(other_token)
  end

  test "a tampered or made-up token is not accepted" do
    assert_nil Job.find_by_tracking_token("#{@job.tracking_token}x")
    assert_nil Job.find_by_tracking_token("nonsense")
  end

  test "the link works until 30 days after the appointment" do
    token = @job.tracking_token

    travel_to @job.scheduled_end + 29.days do
      assert_equal @job, Job.find_by_tracking_token(token)
    end

    travel_to @job.scheduled_end + 31.days do
      assert_nil Job.find_by_tracking_token(token)
    end
  end

  test "an old job no longer offers a tracking link" do
    assert @job.tracking_link_active?

    travel_to @job.scheduled_end + 31.days do
      assert_not @job.tracking_link_active?
    end
  end
end
