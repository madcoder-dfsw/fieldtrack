import { Controller } from "@hotwired/stimulus"

// Submits a filter form as it changes, so there is no separate "apply" step.
// The form's submit button is the fallback when JavaScript is unavailable,
// so it is hidden once this controller is running.
export default class extends Controller {
  static targets = [ "fallback" ]

  connect() {
    this.fallbackTargets.forEach((button) => { button.hidden = true })
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  // For selects and date fields: submit straight away.
  now() {
    clearTimeout(this.timer)
    this.element.requestSubmit()
  }

  // For typing: wait until the user pauses.
  later() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.element.requestSubmit(), 300)
  }
}
