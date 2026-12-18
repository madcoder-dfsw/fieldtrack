if Rails.env.development?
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
      user.password = "FieldTrackDemo123!"
      user.password_confirmation = "FieldTrackDemo123!"
    end

    user.save!
  end

  puts "Seeded #{User.count} employees."
end
