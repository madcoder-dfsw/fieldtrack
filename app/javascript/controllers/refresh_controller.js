import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Re-fetches the current page on a timer. Used on the public tracking page so
// a customer who leaves it open sees the status change without reloading.
//
// Staff pages get pushed updates over a WebSocket instead. The tracking page
// polls so that anonymous visitors never need a WebSocket connection.
export default class extends Controller {
  static values = { interval: { type: Number, default: 30 } }

  connect() {
    this.refresh = this.refresh.bind(this)
    this.timer = setInterval(this.refresh, this.intervalValue * 1000)
    document.addEventListener("visibilitychange", this.refresh)
  }

  disconnect() {
    clearInterval(this.timer)
    document.removeEventListener("visibilitychange", this.refresh)
  }

  // Visiting the current URL with "replace" is a Turbo page refresh: with the
  // morph setting in the layout, only what changed is updated. Skipped while
  // the tab is in the background; coming back to the tab refreshes at once.
  refresh() {
    if (document.hidden) return

    Turbo.visit(window.location.href, { action: "replace" })
  }
}
