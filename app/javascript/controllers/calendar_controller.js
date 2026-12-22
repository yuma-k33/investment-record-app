import { Controller } from "@hotwired/stimulus"
import { Calendar } from "@fullcalendar/core"
import dayGridPlugin from "@fullcalendar/daygrid"
import interactionPlugin from "@fullcalendar/interaction"
import jaLocale from "@fullcalendar/core/locales/ja"

// Connects to data-controller="calendar"
export default class extends Controller {
  connect() {
    this.calendar = new Calendar(this.element, {
      plugins: [dayGridPlugin, interactionPlugin],
      initialView: "dayGridMonth",
      locale: jaLocale,
      headerToolbar: {
        left: "prev,next today",
        center: "title",
        right: ""
      },
      height: "auto"
    })

    this.calendar.render()
  }

  disconnect() {
    this.calendar?.destroy()
    this.calendar = null
  }
}
