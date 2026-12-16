
# Architecture

## Overview

FieldTrack is a server-rendered Ruby on Rails application
using PostgreSQL and Hotwire.

The application follows a monolithic architecture with
clear boundaries between authentication, scheduling,
job management, and reporting.

A monolith is appropriate for a small service business.
It reduces infrastructure requirements, deployment
complexity, and operational overhead.

## Technology Choices

| Technology | Purpose |
| --- | --- |
| Ruby | Application programming language |
| Ruby on Rails | Full-stack application framework |
| PostgreSQL | Relational data storage |
| Active Record | Database access and persistence |
| Turbo | Navigation and partial HTML updates |
| Stimulus | Lightweight browser-side behavior |
| ERB | Server-rendered HTML templates |
| CSS | Responsive application styling |
| Minitest | Automated testing |

## Application Layers

### Controllers

Controllers handle HTTP requests, authentication,
authorization, parameter validation, and responses.

Business rules should not be duplicated across controllers.

### Models

Active Record models represent persistent business entities.

Models define associations, validations, database queries,
and appropriate domain behavior.

### Services

Focused service objects may be introduced for workflows
that coordinate multiple records or require transactions.

Simple operations should remain in conventional Rails
models and controllers.

### Views

ERB templates and reusable partials render HTML.

Turbo handles navigation and partial page updates.
Stimulus is used for browser interactions that require
JavaScript.

The server remains the source of truth for business rules.

## Data Model

### User

Represents an authenticated employee.

Roles:

- Office
- Technician
- Owner

A technician is a user with the technician role rather
than a separate authentication entity.

### Customer

Stores customer contact information, service address,
and relevant notes.

A customer can have multiple jobs.

### Job

Represents a scheduled service appointment.

A job belongs to a customer and an assigned technician.

It contains service details, scheduling information,
current status, and completion information.

### JobStatusEvent

Records a job status change, the responsible user,
the previous status, the new status, and the timestamp.

This provides an audit history without requiring a
full event-sourcing architecture.

## Job Lifecycle

The normal job lifecycle is:

Scheduled -> En Route -> In Progress -> Completed

Office staff can cancel a scheduled or en-route job.

Completed and cancelled jobs are terminal states.

Status changes must be validated on the server.
Changing a job's status and recording its history
must occur within the same database transaction.

Concurrent status changes should be serialized using
appropriate database locking.

## Scheduling and Concurrency

A technician must not have overlapping, non-cancelled
job bookings.

Appointment intervals use inclusive start times and
exclusive end times.

For example:

- 09:00-10:00 and 10:00-11:00 are allowed.
- 09:00-10:30 and 10:00-11:00 are not allowed.

Application-level validation provides helpful error
messages during booking.

A PostgreSQL exclusion constraint provides the final
integrity guarantee, including when simultaneous
booking requests reach the database.

Database conflicts should be handled gracefully and
returned as understandable validation errors.

## Authentication and Authorization

Use the built-in Rails authentication generator as
the foundation for session-based authentication.

Authorization is enforced on the server.

Office staff manage customers, jobs, and scheduling.
Technicians access only their assigned jobs.
Owners have read-only access to operational information.

Hiding a button in the user interface is not considered
sufficient authorization.

## Customer Tracking

Customers access an appointment through a signed,
purpose-specific, expiring tracking link.

Tracking pages expose only the information necessary
to understand the appointment and its current status.

Internal notes, employee details, and other customer
records are not exposed.

## Hotwire Strategy

Turbo Drive provides faster navigation between pages.

Turbo Frames allow job lists and filters to update
independently of the surrounding page.

Turbo Streams update relevant interface elements
after successful operations.

Stimulus manages lightweight interactions such as
filter submission, scheduling form behavior, and
mobile navigation.

WebSocket-based cross-session updates may be introduced
where useful, but are not required for the core workflow.

## Testing Strategy

Automated tests prioritize:

- Model validations.
- Authentication and authorization.
- Scheduling conflicts.
- Concurrent booking protection.
- Job status transitions.
- Transactional status history.
- Customer tracking privacy.
- Owner dashboard calculations.
- End-to-end booking and completion workflows.

Rails' default Minitest framework is sufficient for
the expected application size.

## Deployment

The application should run locally using documented
setup commands and demonstration data.

Production deployment would require HTTPS, secure
credentials, database backups, and application monitoring.
