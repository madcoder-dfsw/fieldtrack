module ApplicationHelper
  # What a customer sees for each status on the public tracking page.
  CUSTOMER_STATUS_HEADLINES = {
    "scheduled" => "Your appointment is booked",
    "en_route" => "Your technician is on the way",
    "in_progress" => "Work is in progress",
    "completed" => "Your job is complete",
    "cancelled" => "This appointment was cancelled"
  }.freeze

  # Button wording for each move: first person for the technician doing the
  # work, neutral for the office updating a job on their behalf.
  TECHNICIAN_ACTIONS = {
    "en_route" => "I'm on my way",
    "in_progress" => "Start job",
    "completed" => "Complete job"
  }.freeze

  OFFICE_ACTIONS = {
    "en_route" => "Mark en route",
    "in_progress" => "Mark started",
    "completed" => "Mark completed",
    "cancelled" => "Cancel job"
  }.freeze

  # The stages a customer sees on the tracking page, in order.
  TRACKING_STEPS = {
    "scheduled" => "Booked",
    "en_route" => "On the way",
    "in_progress" => "In progress",
    "completed" => "Complete"
  }.freeze

  def business_name
    Rails.configuration.x.business_name
  end

  def business_phone
    Rails.configuration.x.business_phone
  end

  def status_label(status)
    status.to_s.humanize
  end

  # The status pill, plus a warning pill when the job is behind schedule.
  def status_badges(job)
    badges = [ tag.span(status_label(job.status), class: "badge badge--#{job.status.dasherize}") ]

    if job.overdue?
      badges << tag.span("Overdue", class: "badge badge--overdue")
    elsif job.late_to_start?
      badges << tag.span("Running late", class: "badge badge--late")
    end

    safe_join(badges, " ")
  end

  def status_action_label(status)
    labels = Current.user.technician? ? TECHNICIAN_ACTIONS : OFFICE_ACTIONS

    labels.fetch(status.to_s)
  end

  def customer_status_headline(job)
    CUSTOMER_STATUS_HEADLINES.fetch(job.status)
  end

  # Each tracking stage with whether it is "done", "current" or "upcoming".
  # Not meaningful for a cancelled job, which the page handles separately.
  def tracking_steps(job)
    reached = TRACKING_STEPS.keys.index(job.status).to_i

    TRACKING_STEPS.values.each_with_index.map do |label, index|
      state =
        if job.completed? || index < reached
          "done"
        elsif index == reached
          "current"
        else
          "upcoming"
        end

      [ label, state ]
    end
  end

  def clock(time)
    time.strftime("%-l:%M %p")
  end

  def short_date(date)
    date.strftime("%a, %b %-d")
  end

  def long_date(date)
    date.strftime("%A, %B %-d, %Y")
  end

  # "Today", "Tomorrow", "Yesterday", or the date.
  def day_name(date)
    case (date.to_date - Time.zone.today).to_i
    when 0 then "Today"
    when 1 then "Tomorrow"
    when -1 then "Yesterday"
    else short_date(date)
    end
  end

  def time_window(job)
    "#{clock(job.scheduled_start)} – #{clock(job.scheduled_end)}"
  end

  def appointment(job)
    "#{day_name(job.scheduled_start)}, #{time_window(job)}"
  end

  def duration_label(minutes)
    hours, rest = minutes.divmod(60)

    return "#{rest} min" if hours.zero?
    return pluralize(hours, "hour") if rest.zero?

    "#{hours} h #{rest} min"
  end

  def hours_label(hours)
    "#{number_with_precision(hours, precision: 1, strip_insignificant_zeros: true)} h"
  end

  def datetime_local_value(time)
    time&.strftime("%Y-%m-%dT%H:%M")
  end

  def maps_url(address)
    query = { api: 1, query: address }.to_query

    "https://www.google.com/maps/search/?#{query}"
  end

  # One line of the activity feed: "Alex Morgan started Furnace repair".
  def event_summary(event)
    verb =
      case event.to_status
      when "scheduled" then "booked"
      when "en_route" then "is on the way to"
      when "in_progress" then "started"
      when "completed" then "completed"
      when "cancelled" then "cancelled"
      end

    "#{event.user.name} #{verb}"
  end

  def event_title(event)
    event.booking? ? "Booked" : status_label(event.to_status)
  end

  # Subscribes the page to refresh broadcasts for the jobs this user can see.
  # A broadcast carries no data; the page simply re-fetches itself.
  def live_job_updates
    if Current.user.technician?
      turbo_stream_from :technician, Current.user.id
    else
      turbo_stream_from :dispatch
    end
  end

  def nav_link(label, path, active: current_page?(path))
    link_to label, path, class: class_names("nav__link", "nav__link--active": active),
      aria: { current: (active ? "page" : nil) }
  end

  # A share of a maximum as a CSS percentage, for bar lengths.
  def percent_of(value, maximum)
    return 0 if maximum.to_f.zero?

    (value.to_f / maximum * 100).round(1)
  end
end
