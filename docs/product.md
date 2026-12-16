
# FieldTrack - Product Overview

## Problem

Small home-service businesses often coordinate jobs using
whiteboards, spreadsheets, and phone calls. As the business
grows, this creates several operational problems:

- Technicians get double-booked.
- Office staff have limited visibility into job progress.
- Technicians do not always know their next assignment.
- Customers repeatedly call for appointment updates.
- The owner cannot easily measure business performance.

FieldTrack brings these workflows into a single application.

## Users

### Office Staff

Office staff are responsible for customer management,
booking jobs, and coordinating technicians.

They should be able to:

- Create and update customer records.
- Create, edit, and cancel jobs.
- Assign and reassign technicians.
- View the daily schedule.
- Detect scheduling conflicts before confirming a booking.
- Monitor job progress.
- Share a tracking link with a customer.

### Technician

Technicians primarily use the application on mobile devices
while working in the field.

They should be able to:

- View their assigned jobs.
- See their upcoming appointments in chronological order.
- Access relevant customer and service information.
- Mark themselves as en route.
- Start and complete a job.
- Add job completion notes.

Technicians cannot modify another technician's jobs or
change their own scheduled appointment times.

### Owner

The owner needs operational visibility without having to
manually compile information from multiple sources.

The dashboard should show:

- Total scheduled jobs.
- Jobs currently in progress.
- Completed jobs.
- Cancelled jobs.
- Overdue jobs.
- Job completion rate.
- Workload by technician.

### Customer

Customers do not need an account.

They can access a restricted job tracking page through
a secure link shared by the office.

The page shows the appointment window and current status.

## Core Workflows

### Booking a Job

1. Office staff select or create a customer.
2. They enter the service details.
3. They select a technician.
4. They choose a scheduled start and end time.
5. The system checks for scheduling conflicts.
6. The booking is saved if the assignment is valid.

### Completing a Job

1. The technician opens their assigned jobs.
2. The technician marks the job as en route.
3. On arrival, the technician starts the job.
4. The technician completes the work and adds notes.
5. The job status and history are updated.
6. Office staff and the owner can see the latest status.

## Success Criteria

- Office staff can book and assign a job.
- Overlapping bookings for a technician are prevented.
- Technicians can easily access their jobs on mobile.
- Invalid job status transitions are rejected.
- Users cannot access records outside their permissions.
- The owner can understand the current state of operations.
- Customers can check their appointment status.
- Critical business rules have automated test coverage.

## Out of Scope

- Invoicing and payments.
- Live GPS tracking.
- Automatic route optimization.
- Inventory management.
- SMS and email automation.
- Offline-first mobile applications.
- Multiple business accounts.
