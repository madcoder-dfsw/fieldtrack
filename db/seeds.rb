# Demo data: the company's eleven staff, a customer list, and about three
# weeks of jobs around today so every screen has something realistic on it.
#
# Runs in development, or anywhere with SEED_DEMO_DATA=1 (for a hosted demo).
# Jobs are placed relative to the moment you seed, so re-run
# `bin/rails db:seed:replant` to get a fresh "today" before a demo.
if Rails.env.development? || ENV["SEED_DEMO_DATA"] == "1"
  password = "FieldTrackDemo123!"

  employees = [
    [ "Sarah Mitchell", "office@fieldtrack.example", :office ],
    [ "Emily Carter", "emily@fieldtrack.example", :office ],

    [ "Alex Morgan", "alex@fieldtrack.example", :technician ],
    [ "James Wilson", "james@fieldtrack.example", :technician ],
    [ "Daniel Brown", "daniel@fieldtrack.example", :technician ],
    [ "Michael Davis", "michael@fieldtrack.example", :technician ],
    [ "Ryan Taylor", "ryan@fieldtrack.example", :technician ],
    [ "Chris Anderson", "chris@fieldtrack.example", :technician ],
    [ "David Thomas", "david@fieldtrack.example", :technician ],
    [ "Ben Martin", "ben@fieldtrack.example", :technician ],

    [ "Robert Johnson", "owner@fieldtrack.example", :owner ]
  ]

  employees.each do |name, email, role|
    user = User.find_or_initialize_by(email_address: email)

    user.name = name
    user.role = role

    if user.new_record?
      user.password = password
      user.password_confirmation = password
    end

    user.save!
  end

  puts "Seeded #{User.count} employees."

  if Customer.none?
    [
      [ "John Smith", "519-555-0101", "john.smith@example.com", "123 Main Street, Kitchener", "Side door. Dog in the yard." ],
      [ "Jane Wilson", "519-555-0102", "jane.wilson@example.com", "456 King Street West, Kitchener", nil ],
      [ "Priya Patel", "519-555-0103", "priya.patel@example.com", "78 Erb Street East, Waterloo", "Prefers a call 30 minutes before arrival." ],
      [ "Marcus Lee", "519-555-0104", nil, "9 Weber Street North, Waterloo", nil ],
      [ "Olivia Tremblay", "519-555-0105", "olivia.t@example.com", "310 Victoria Street South, Kitchener", "Gate code 4411." ],
      [ "Ahmed Hassan", "519-555-0106", "ahmed.hassan@example.com", "52 Bridgeport Road, Waterloo", nil ],
      [ "Sofia Rossi", "519-555-0107", nil, "1200 Fischer-Hallman Road, Kitchener", "Unit 14, buzz 014." ],
      [ "Liam O'Connor", "519-555-0108", "liam.oconnor@example.com", "27 Hespeler Road, Cambridge", nil ],
      [ "Grace Kim", "519-555-0109", "grace.kim@example.com", "88 Northfield Drive, Waterloo", nil ],
      [ "Noah Dubois", "519-555-0110", nil, "640 Belmont Avenue, Kitchener", "Elderly customer, please knock loudly." ],
      [ "Emma Nowak", "519-555-0111", "emma.nowak@example.com", "15 Queen Street, Cambridge", nil ],
      [ "Lucas Martin", "519-555-0112", "lucas.martin@example.com", "402 Lancaster Street, Kitchener", nil ],
      [ "Hannah Schmidt", "519-555-0113", nil, "71 Columbia Street West, Waterloo", "Park on the street, shared driveway." ],
      [ "Ethan Clarke", "519-555-0114", "ethan.clarke@example.com", "233 Ottawa Street South, Kitchener", nil ],
      [ "Maple Leaf Dental", "519-555-0115", "office@mapleleafdental.example", "500 University Avenue, Waterloo", "Commercial unit. Check in at reception." ],
      [ "Riverside Cafe", "519-555-0116", "hello@riversidecafe.example", "12 Water Street, Cambridge", "Closed Mondays. Rear entrance for deliveries." ]
    ].each do |name, phone, email, address, notes|
      Customer.create!(name: name, phone: phone, email: email, address: address, notes: notes)
    end

    puts "Seeded #{Customer.count} customers."
  end

  if Job.none?
    # A fixed seed keeps the demo data the same shape every time.
    random = Random.new(42)
    now = Time.current
    today = Time.zone.today

    office_staff = User.office.order(:id).to_a
    technicians = User.technician.order(:id).to_a
    customers = Customer.order(:id).to_a

    services = [
      [ "Furnace tune-up", "Annual inspection and clean. Check filter and ignitor." ],
      [ "Kitchen plumbing repair", "Leak under the sink, slow drain." ],
      [ "Water heater replacement", "Replace 40 gallon tank. Old unit to be removed." ],
      [ "Air conditioner service", "Not cooling evenly. Check refrigerant and coils." ],
      [ "Electrical panel inspection", "Breaker trips when the dryer runs." ],
      [ "Bathroom fan installation", "Replace noisy fan, vent to the outside." ],
      [ "Thermostat installation", "Customer supplied smart thermostat." ],
      [ "Drain cleaning", "Main floor bathroom backing up." ],
      [ "Dishwasher hookup", "New appliance delivered, needs connecting." ],
      [ "Outlet repair", "Two dead outlets in the living room." ]
    ]

    completion_notes = [
      "All working. Tested with the customer before leaving.",
      "Replaced the faulty part and cleaned up. No further issues found.",
      "Completed as booked. Recommended a follow-up check in six months.",
      "Done. Customer would like a quote for a second unit.",
      nil
    ]

    # Each technician's day is drawn from these slots, so nobody is ever
    # double-booked: [start hour, start minute, length in minutes].
    slots = [
      [ 8, 0, 90 ],
      [ 10, 0, 90 ],
      [ 12, 30, 60 ],
      [ 14, 0, 120 ],
      [ 16, 30, 60 ]
    ]

    record = lambda do |job, user, from, to, at, note = nil|
      job.status_events.create!(user: user, from_status: from, to_status: to, note: note, created_at: at)
    end

    ((today - 10)..(today + 7)).each do |date|
      next if date.sunday?

      technicians.each do |technician|
        # A technician is only ever sent to one job at a time.
        underway = false

        slots.sample(random.rand(2..4), random: random).sort.each do |hour, minute, length|
          starts_at = date.in_time_zone.change(hour: hour, min: minute)
          ends_at = starts_at + length.minutes
          title, description = services.sample(random: random)
          booked_by = office_staff.sample(random: random)
          booked_at = [ starts_at - random.rand(2..6).days, now - random.rand(1..48).hours ].min
          roll = random.rand

          # What has happened to this job by now. Past jobs are nearly all
          # completed; a few are cancelled, and a couple from the last two
          # days were never closed, so the "needs attention" lists have
          # something to show.
          status =
            if roll < 0.06
              "cancelled"
            elsif ends_at <= now
              recently = date >= today - 1
              recently && roll > 0.93 ? "in_progress" : "completed"
            elsif starts_at <= now
              roll > 0.85 ? "en_route" : "in_progress"
            elsif starts_at <= now + 25.minutes && !underway
              "en_route"
            else
              "scheduled"
            end

          underway ||= date == today && %w[en_route in_progress].include?(status)

          job = Job.create!(
            customer: customers.sample(random: random),
            technician: technician,
            title: title,
            description: description,
            scheduled_start: starts_at,
            scheduled_end: ends_at,
            status: status,
            completion_notes: (completion_notes.sample(random: random) if status == "completed"),
            created_at: booked_at
          )

          record.call(job, booked_by, nil, "scheduled", booked_at)

          if status == "cancelled"
            cancelled_at = [ starts_at - 1.day, now ].min
            record.call(job, booked_by, "scheduled", "cancelled", cancelled_at, "Customer asked to rebook")
            next
          end

          next if status == "scheduled"

          set_off_at = [ starts_at - random.rand(10..25).minutes, now ].min
          record.call(job, technician, "scheduled", "en_route", set_off_at)
          next if status == "en_route"

          started_at = [ starts_at + random.rand(0..10).minutes, now ].min
          record.call(job, technician, "en_route", "in_progress", started_at)
          next if status == "in_progress"

          finished_at = [ ends_at - random.rand(0..15).minutes, now ].min
          record.call(job, technician, "in_progress", "completed", finished_at)
        end
      end
    end

    puts "Seeded #{Job.count} jobs with #{JobStatusEvent.count} status events."
  end

  puts "Sign in with any seeded account, for example office@fieldtrack.example / #{password}"
end
