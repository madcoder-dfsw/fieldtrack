# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_18_150100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "pg_catalog.plpgsql"

  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "email"
    t.string "phone", null: false
    t.text "address", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_customers_on_name"
  end

  create_table "job_status_events", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "user_id", null: false
    t.string "from_status"
    t.string "to_status", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.index ["created_at"], name: "index_job_status_events_on_created_at"
    t.index ["job_id"], name: "index_job_status_events_on_job_id"
    t.index ["user_id"], name: "index_job_status_events_on_user_id"
  end

  create_table "jobs", force: :cascade do |t|
    t.bigint "customer_id", null: false
    t.bigint "technician_id", null: false
    t.string "title", null: false
    t.text "description"
    t.datetime "scheduled_start", null: false
    t.datetime "scheduled_end", null: false
    t.string "status", default: "scheduled", null: false
    t.text "completion_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_jobs_on_customer_id"
    t.index ["scheduled_start"], name: "index_jobs_on_scheduled_start"
    t.index ["status"], name: "index_jobs_on_status"
    t.index ["technician_id", "scheduled_start"], name: "index_jobs_on_technician_id_and_scheduled_start"
    t.index ["technician_id"], name: "index_jobs_on_technician_id"
    t.check_constraint "scheduled_end > scheduled_start", name: "jobs_valid_time_range"
    t.check_constraint "status::text = ANY (ARRAY['scheduled'::character varying, 'en_route'::character varying, 'in_progress'::character varying, 'completed'::character varying, 'cancelled'::character varying]::text[])", name: "jobs_valid_status"
    t.exclusion_constraint "technician_id WITH =, tsrange(scheduled_start, scheduled_end) WITH &&", where: "status <> 'cancelled'", using: :gist, name: "jobs_no_technician_overlap"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.integer "role", default: 1, null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.check_constraint "role = ANY (ARRAY[0, 1, 2])", name: "users_valid_role"
  end

  add_foreign_key "job_status_events", "jobs"
  add_foreign_key "job_status_events", "users"
  add_foreign_key "jobs", "customers"
  add_foreign_key "jobs", "users", column: "technician_id"
  add_foreign_key "sessions", "users"
end
