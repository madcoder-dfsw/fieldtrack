import { Controller } from "@hotwired/stimulus"

// Keeps the booking form's technician picker in step with the chosen time.
//
// The picker is a Turbo Frame rendered by the server. Whenever the appointment
// window changes, this controller points the frame at the availability URL for
// the new window and Turbo swaps in a fresh list showing who is free. The
// server stays the only place that decides what "free" means.
export default class extends Controller {
  static targets = [ "start", "end", "picker" ]
  static values = { url: String, jobId: String }

  connect() {
    this.previousStart = this.startTarget.value
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  // Moving the start moves the end with it, keeping the appointment's length.
  startChanged() {
    const before = Date.parse(this.previousStart)
    const after = Date.parse(this.startTarget.value)
    const end = Date.parse(this.endTarget.value)

    if (![ before, after, end ].some(Number.isNaN)) {
      this.endTarget.value = toInputValue(new Date(end + (after - before)))
    }

    this.previousStart = this.startTarget.value
    this.refresh()
  }

  refresh() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.loadPicker(), 200)
  }

  loadPicker() {
    if (!this.startTarget.value || !this.endTarget.value) return

    const url = new URL(this.urlValue, window.location.origin)
    url.searchParams.set("scheduled_start", this.startTarget.value)
    url.searchParams.set("scheduled_end", this.endTarget.value)

    // Keep the current choice selected in the reloaded list.
    const chosen = this.element.querySelector("input[name='job[technician_id]']:checked")
    if (chosen) url.searchParams.set("technician_id", chosen.value)

    // When editing, the job must not count as a clash with itself.
    if (this.jobIdValue) url.searchParams.set("job_id", this.jobIdValue)

    this.pickerTarget.src = url.toString()
  }
}

// Formats a Date the way <input type="datetime-local"> expects: local time, no zone.
function toInputValue(date) {
  const pad = (number) => String(number).padStart(2, "0")

  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}` +
    `T${pad(date.getHours())}:${pad(date.getMinutes())}`
}
