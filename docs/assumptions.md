
# Assumptions and Trade-offs

The original brief intentionally leaves several business
and technical decisions open. The following assumptions
define the initial scope of FieldTrack.

## Business

1. The application serves a single service business.
   Multi-tenancy is not required.

2. The initial business has eight technicians, two office
   employees, and one owner.

3. Employees have individual accounts.

4. Account provisioning is handled administratively.
   Public employee registration is not required.
   Initial demonstration accounts are created through seeds.

5. A customer may book multiple jobs.

6. Each job requires exactly one assigned technician.

## Scheduling

7. Each job has a scheduled start and end time.

8. A job's end time must be later than its start time.

9. Technicians cannot have overlapping non-cancelled
   appointments.

10. Back-to-back appointments are allowed.

11. Travel time is considered manually by office staff.
    Automatic travel-time estimation is outside the scope.

12. Cancelled appointments release their scheduled time.

13. Completed appointments remain part of scheduling history.

14. The business operates in one configurable time zone.
    America/Toronto is the initial default.
    Timestamps are stored in UTC.

15. Office staff manage scheduling and reassignment.
    Technicians cannot modify appointment times.

## Job Management

16. Jobs follow a predefined status workflow.

17. Office staff can cancel scheduled or en-route jobs.

18. Completed and cancelled jobs cannot be reopened.

19. Jobs cannot be deleted through the application.
    Cancellation preserves historical information.

20. Status changes record who performed the action and when.

21. Technicians are responsible for updating their own jobs.
    Office staff can also move a job forward on a technician's
    behalf, for example when they phone in. The history records
    who made each change.

22. An unfinished, non-cancelled job becomes overdue when
    its scheduled end time has passed.

## Customer Tracking

23. Customers do not need authenticated accounts.

24. Office staff can generate a signed customer tracking link.

25. Tracking links expire 30 days after the scheduled appointment.
    Counting from the day the link was created would break the
    link for any job booked more than a month ahead.

26. Tracking pages expose only appointment information
    and customer-facing job status.

27. Customer links are bearer credentials and should only
    be shared with the intended recipient.

28. Individual link revocation and automated notification
    delivery are future improvements.

## Reporting

29. The owner has read-only access to operational reports, and
    to jobs, the schedule, and customers.

30. Completion rate is completed jobs divided by
    non-cancelled jobs scheduled during the selected period.

31. Technician workload is measured using job count
    and scheduled duration.

32. Financial reporting is not included because the
    application does not track revenue or payments.

## Technical Decisions

33. A Rails monolith is preferred over microservices
    because of the size of the business.

34. PostgreSQL is selected for relational integrity,
    transactions, and scheduling constraints.

35. Business rules are enforced on the server.

36. Hotwire is preferred over a separate JavaScript SPA
    to avoid duplicated application state and unnecessary
    API complexity.

37. Minitest is used to minimize additional dependencies.

38. Mobile-responsive web pages are sufficient for the
    initial technician experience.

39. Local run instructions and realistic demonstration
    data are sufficient for the take-home submission.

## Decisions Made During the Build

These came up while building and were not covered above.

40. A job belongs to the day, and to the reporting period, that
    its scheduled start falls in.

41. Jobs can be booked in the past, so work done without the
    system can still be recorded. Such a job shows as overdue
    until it is completed.

42. A job is "running late" when its start time has passed and
    work has not begun. Late and overdue jobs are listed together
    as "needs attention" for the office and the owner.

43. A job that is in progress cannot be cancelled. The technician
    completes it and explains in the completion notes.

44. Technicians cannot cancel jobs. Cancelling is an office
    decision, usually after speaking to the customer.

45. The system does not stop a technician having two jobs underway.
    Forcing them to close one first would block them in the field
    whenever an earlier job was left open by mistake. The open job
    stays at the top of their list instead.

46. The history records the booking and every status change.
    Rescheduling and reassignment are not recorded yet.

47. Completion notes are optional.

48. A customer's internal notes are visible to all staff,
    including the technician on the job (gate codes, pets).
    They never appear on the customer tracking page.

49. Staff pages update live. The customer tracking page checks
    for changes every 30 seconds instead, so anonymous visitors
    never open a WebSocket connection.

50. Staff pages require a current browser. The customer tracking
    page does not, because customers use whatever phone they have.

51. The business name and phone number shown to customers are
    configuration values, not data in the database.

## Future Improvements

- Employee account management through an owner interface.
- Recurring appointments.
- Multiple technicians per job.
- Technician working hours and availability.
- Vacation and absence management.
- Automatic travel-time estimation.
- SMS and email notifications.
- Customer tracking link revocation.
- Offline support for technicians.
- Invoicing and payment integrations.
- Production monitoring and automated backups.
- Multi-business support if demand justifies it.
