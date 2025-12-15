// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// and follow the instructions.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import topbar from "../vendor/topbar"

let csrfToken = document
  .querySelector("meta[name='csrf-token']")
  .getAttribute("content")

// Hooks
let Hooks = {}

Hooks.FocusGame = {
  mounted() {
    // Focus so key presses work immediately
    this.el.focus()
  },
  updated() {
    // Keep focus after updates, but do not steal focus from inputs elsewhere
    if (document.activeElement !== this.el) this.el.focus()
  }
}

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", (_info) => topbar.show(300))
window.addEventListener("phx:page-loading-stop", (_info) => topbar.hide())

// Connect LiveSocket
let liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: Hooks
})

// Expose liveSocket on window for web console debug logs and latency simulation:
window.liveSocket = liveSocket

// Connect if there are any LiveViews on the page
liveSocket.connect()

// Handle LiveView events
window.addEventListener("phx:js-exec", ({detail}) => {
  document.querySelectorAll(detail.to).forEach((el) => {
    liveSocket.execJS(el, el.getAttribute(detail.attr))
  })
})
