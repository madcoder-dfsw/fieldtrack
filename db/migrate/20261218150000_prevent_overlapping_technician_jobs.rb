class PreventOverlappingTechnicianJobs < ActiveRecord::Migration[8.1]
  # The model validation gives office staff a readable error, but two people
  # booking the same technician at the same moment can both pass it. This
  # constraint is the guarantee: PostgreSQL refuses a second non-cancelled job
  # whose time range overlaps for the same technician.
  #
  # tsrange defaults to [start, end), so back-to-back jobs are allowed.
  #
  # If this fails on an existing database, it already contains double-booked
  # jobs. Fix or cancel them first (or run bin/rails db:reset in development).
  def change
    enable_extension "btree_gist"

    add_exclusion_constraint :jobs,
      "technician_id WITH =, tsrange(scheduled_start, scheduled_end) WITH &&",
      where: "status <> 'cancelled'",
      using: :gist,
      name: "jobs_no_technician_overlap"
  end
end
