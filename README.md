# FieldTrack

A job tracker for a small home-services company: eight technicians, two people
in the office, one owner. It is built to replace the whiteboard, the shared
spreadsheet and most of the phone calls.

Built with Ruby on Rails 8.1, PostgreSQL and Hotwire (Turbo and Stimulus).
No JavaScript build step and no CSS framework.

## What it does

| Problem in the brief | What FieldTrack does about it |
| --- | --- |
| Jobs get double-booked | The booking form shows who is free for the chosen time as you pick it. A clashing booking is refused with an explanation, and a PostgreSQL constraint makes a double-booking impossible even when two people book at the same moment. |
| Technicians don't know what's next | Each technician has a phone-sized "My Jobs" page: the current or next job on top, then today, then the next two weeks. A new or changed job appears on their phone without reloading. |
| Customers keep calling | Every job has a tracking link the office can send. The customer sees the appointment time and a live status ("on the way", "in progress") without an account. |
| The owner has no clear picture | The owner's overview shows what every technician is doing right now, jobs that are behind, recent activity, and completion and workload figures for a chosen period. |

By role:

- **Office**: customers (search, add, edit), book and reschedule jobs, reassign
  technicians, cancel jobs, a day board with every technician on one timeline,
  a list of jobs that are running late, and the customer tracking link.
- **Technician**: sees only their own jobs. One tap for "I'm on my way" and
  "Start job"; completing a job takes optional notes. Customer phone and a
  maps link are on the job.
- **Owner**: read-only. Live team status, jobs needing attention, activity
  feed, and performance for today, this week, this month or the last 30 days.
- **Customer**: no account. A signed link shows the appointment and its status.

## Run it

You need:

- Ruby 3.4 (the exact version is in `.ruby-version`)
- PostgreSQL 14 or newer, with the standard `btree_gist` extension available
  (it ships with PostgreSQL; on Debian and Ubuntu it is in `postgresql-contrib`)

Then:

```sh
bin/setup
```

That installs the gems, creates the databases, loads the schema, seeds demo
data and starts the server at http://localhost:3000.

If PostgreSQL needs a host, user or password, set `DATABASE_URL` first:

```sh
export DATABASE_URL=postgres://postgres:postgres@localhost:5432
```

If you already had a development database from an earlier commit, run
`bin/rails db:migrate` and then `bin/rails db:seed`.

### Demo accounts

In development the sign-in page has one-click buttons for each role. All
seeded accounts use the password `FieldTrackDemo123!`.

| Role | Email |
| --- | --- |
| Office | `office@fieldtrack.example` (also `emily@`) |
| Technician | `alex@fieldtrack.example` (also `james@`, `daniel@`, `michael@`, `ryan@`, `chris@`, `david@`, `ben@`) |
| Owner | `owner@fieldtrack.example` |

The demo jobs are placed around the moment you seed, so "today" has jobs that
are finished, underway, late and still to come. To get a fresh "today":

```sh
bin/rails db:seed:replant
```

### A five-minute tour

1. Sign in as **Office**. The Dispatch page shows today's board and anything
   running late.
2. Choose **Book job**. Change the start time and watch the technician list
   update to show who is free and who is busy. Try to book a busy technician.
3. Open a job and copy the **customer tracking link**. Open it in a private
   window: that is what the customer sees.
4. In a second browser, sign in as **Technician** (Alex) and press
   **I'm on my way**. The office board, the owner's overview and the
   customer's page all change without a reload.
5. Sign in as **Owner** for the overview.

### Tests and checks

```sh
bin/rails test   # the test suite
bin/ci           # tests plus RuboCop, Brakeman and dependency audits
```

The tests concentrate on the rules that would hurt if they broke:
double-booking (including the database constraint), the status workflow and
its history, who may see and change what, the public tracking page's privacy,
and the owner's figures.

### Deployment

There is no hosted copy; the steps above are the supported way to run it.
The repository still has the Dockerfile and Kamal configuration that Rails
generates, untouched and untested. A production deployment would need a
mail server for password resets and the usual HTTPS, backups and monitoring.

## How it is put together

A conventional Rails monolith. The longer write-up is in
[`docs/architecture.md`](docs/architecture.md); these are the parts worth
knowing first.

**Double-booking is stopped in three places.** The booking form shows
availability before anything is saved (`Job.conflicts_by_technician`). A model
validation refuses an overlap with a message naming the clash. An exclusion
constraint in PostgreSQL (`jobs_no_technician_overlap`) is the guarantee,
because two simultaneous requests can both pass a validation. A constraint
failure is turned back into an ordinary form error (`Job#save_booking`).
Ranges are start-inclusive and end-exclusive, so back-to-back jobs are fine,
and a cancelled job frees its time.

**The job workflow lives in one method.** `Job#transition_to` is the only way
a status changes: Scheduled → En route → In progress → Completed, with
cancellation allowed before work starts. It locks the row, checks the move,
saves, and writes a `JobStatusEvent` (who, from, to, when) in one transaction.
Two people acting on the same job at once are handled one after the other.

**Live updates carry no data.** When a job changes, the model broadcasts a
Turbo "refresh" to the office and owner pages and to the assigned technician.
Each open page re-fetches itself through its normal controller and Turbo
morphs in the difference. Because nothing but "refresh" goes over the
WebSocket, nobody can receive something their role should not see, and there
is no second set of templates to keep in step.

**Where Hotwire is used.**

- Turbo Frames: the job and customer lists filter in place, the schedule
  moves between days, the owner's period switch swaps one section, and the
  booking form's technician picker reloads as the time changes.
- Turbo Streams: the refresh broadcasts above.
- Stimulus: four small controllers in `app/javascript/controllers`
  (submit a filter as it changes, drive the technician picker, copy the
  tracking link, poll the tracking page).

**Authorization is on the server.** Each controller states which roles may
use it. A technician's job queries start from their own jobs, so another
technician's job is simply not found. Hiding a button is never the control.

**The tracking page is deliberately separate.** It has its own controller and
layout, no session, and shows only the job title, the appointment time and
the status. The link is a signed token that is valid only for tracking and
expires 30 days after the appointment.

**Reporting is plain Ruby.** `BusinessReport`, `DaySchedule` and `TeamStatus`
are small objects in `app/models` with their own tests. The charts are HTML
and CSS, each with a table of the same figures.

## Assumptions

The brief is open, so these are the calls I made. The full list, with
reasons, is in [`docs/assumptions.md`](docs/assumptions.md).

- One business, one time zone (America/Toronto by default, configurable).
- Staff accounts are created by seeds or the console. There is no sign-up.
- A job has exactly one technician and a scheduled start and end.
- Travel time is the office's judgement; back-to-back bookings are allowed.
- Only the office books, reschedules, reassigns and cancels. A job can be
  edited only while it is still scheduled.
- Technicians update their own jobs. The office can also move a job forward
  for a technician who phones in, and the history shows who did it.
- A job that is in progress cannot be cancelled; it is completed with notes.
  Completed and cancelled jobs are final. Jobs are never deleted.
- "Overdue" means unfinished after its scheduled end. "Running late" means
  not started after its scheduled start.
- The owner sees everything and changes nothing.
- Customers get a link, not an account. The link shows no staff names,
  internal notes or other customer details.
- Completion rate is completed jobs divided by non-cancelled jobs scheduled
  in the period. There is no revenue reporting because there is no invoicing.

## What I'd do next

Roughly in the order I would pick them up:

1. **Browser tests** for the Hotwire behaviour (the technician picker, live
   refresh). Today these are covered at request level only.
2. **Send the tracking link automatically** by text or email at booking and
   again when the technician sets off. It is the biggest remaining cut to
   phone calls.
3. **Undo for a mistaken tap.** A technician who presses "on my way" on the
   wrong job currently needs the office to sort it out.
4. **History for rescheduling and reassignment.** Only status changes are
   recorded today.
5. **Arrival and duration reporting.** The status history already holds the
   timestamps for on-time arrival and actual versus scheduled length.
6. **Working hours, time off and travel buffers** in the availability check.
7. **Staff management screens** for the owner, and a password policy.
8. **Drag and drop on the board**, an unassigned-jobs queue, recurring jobs
   and jobs needing two technicians.
9. **Offline support** for technicians with poor signal.
10. **Production readiness**: mail delivery, error monitoring, backups, and
    a single-database configuration for small hosts.

## How I used AI

AI tools were used heavily, as the brief asks, with the documents in `docs/`
as the fixed reference.

- **Scope first.** The product scope, architecture and assumptions in `docs/`
  were written before any feature code (second commit), so that every later
  AI session worked from decisions already made rather than inventing them.
- **Feature by feature.** Authentication and roles, customers, and booking
  were each built and committed separately, with tests.
- **A gap review against the brief.** With those in place, a Claude Code
  session compared the repository with the brief and with `docs/`, listed
  what was missing (technician updates, the owner's view, double-booking
  protection, customer tracking, real use of Hotwire, demo data, this
  README), and built it in that order. Where the session's choices differ
  from the original documents, the documents were updated and the reason is
  noted in `docs/assumptions.md`.
- **Checks on the AI's work.** Each business rule has a test, so a change
  that breaks one fails loudly. The overlap constraint's SQL was also run
  directly against PostgreSQL 16 to confirm each case (overlap, back-to-back,
  cancelled, other technician).

The session transcripts are submitted alongside this repository.
