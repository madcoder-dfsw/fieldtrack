class CreateJobStatusEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :job_status_events do |t|
      t.references :job, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      # from_status is empty for the first event, which records the booking.
      t.string :from_status
      t.string :to_status, null: false
      t.text :note

      t.datetime :created_at, null: false
    end

    add_index :job_status_events, :created_at
  end
end
