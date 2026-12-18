class CreateJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :jobs do |t|
      t.references :customer, null: false, foreign_key: true
      t.references :technician, null: false,
        foreign_key: { to_table: :users }

      t.string :title, null: false
      t.text :description
      t.datetime :scheduled_start, null: false
      t.datetime :scheduled_end, null: false
      t.string :status, null: false, default: "scheduled"
      t.text :completion_notes

      t.timestamps
    end

    add_index :jobs, :scheduled_start
    add_index :jobs, :status
    add_index :jobs, [ :technician_id, :scheduled_start ]

    add_check_constraint :jobs,
      "scheduled_end > scheduled_start",
      name: "jobs_valid_time_range"

    add_check_constraint :jobs,
      "status IN ('scheduled', 'en_route', 'in_progress', 'completed', 'cancelled')",
      name: "jobs_valid_status"
  end
end
