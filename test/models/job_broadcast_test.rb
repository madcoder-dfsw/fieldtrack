require "test_helper"

# Live updates: a change to a job tells the office board and the assigned
# technician's phone to refresh. The message itself carries no job data.
class JobBroadcastTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    @technician = create_user(:technician)
    @job = create_job(technician: @technician)
  end

  test "a status change refreshes the office and the assigned technician" do
    assert_broadcasts("dispatch", 1) do
      assert_broadcasts("technician:#{@technician.id}", 1) do
        @job.transition_to("en_route", by: @technician)
      end
    end
  end

  test "reassigning a job refreshes both technicians" do
    new_technician = create_user(:technician)

    assert_broadcasts("technician:#{@technician.id}", 1) do
      assert_broadcasts("technician:#{new_technician.id}", 1) do
        @job.update!(technician: new_technician)
      end
    end
  end

  test "a refused change broadcasts nothing" do
    assert_no_broadcasts("dispatch") do
      @job.transition_to("completed", by: @technician)
    end
  end
end
