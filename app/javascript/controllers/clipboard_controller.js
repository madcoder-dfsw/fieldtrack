import { Controller } from "@hotwired/stimulus"

// Copies the tracking link so office staff can paste it into a text or email.
export default class extends Controller {
  static targets = [ "source", "button" ]

  disconnect() {
    clearTimeout(this.timer)
  }

  async copy() {
    this.sourceTarget.select()

    try {
      await navigator.clipboard.writeText(this.sourceTarget.value)
    } catch {
      // Older browsers, or a page not served over HTTPS.
      document.execCommand("copy")
    }

    this.buttonTarget.textContent = "Copied"
    clearTimeout(this.timer)
    this.timer = setTimeout(() => { this.buttonTarget.textContent = "Copy" }, 2000)
  }
}
