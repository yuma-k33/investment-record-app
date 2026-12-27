import { Controller } from "@hotwired/stimulus"
import { Calendar } from "@fullcalendar/core"
import dayGridPlugin from "@fullcalendar/daygrid"
import interactionPlugin from "@fullcalendar/interaction"
import jaLocale from "@fullcalendar/core/locales/ja"

// Connects to data-controller="calendar"
export default class extends Controller {
  static targets = ["calendar", "error"]

  static values = {
    dailyProfitLossesUrl: String,
    dailyProfitLossDetailUrl: String
  }

  connect() {
    this.calendarTarget.dataset.loadState = "loading"

    this.calendar = new Calendar(this.calendarTarget, {
      plugins: [dayGridPlugin, interactionPlugin],
      initialView: "dayGridMonth",
      locale: jaLocale,
      headerToolbar: {
        left: "prev,next today",
        center: "title",
        right: ""
      },
      height: "auto",
      dateClick: (info) => {
        this.openDailyProfitLossDetail(info.dateStr)
      },
      eventClick: (info) => {
        this.openDailyProfitLossDetail(info.event.startStr)
      },
      loading: (isLoading) => {
        if (isLoading) {
          this.calendarTarget.dataset.loadState = "loading"
        } else {
          this.calendarTarget.dataset.loadState =
            this.errorTarget.classList.contains("hidden") ? "loaded" : "error"
        }
      },
      events: async (fetchInfo, successCallback, failureCallback) => {
        const startDate = fetchInfo.startStr.slice(0, 10)
        const endDate = fetchInfo.endStr.slice(0, 10)

        const url = new URL(
          this.dailyProfitLossesUrlValue,
          window.location.origin
        )

        url.searchParams.set("start", startDate)
        url.searchParams.set("end", endDate)

        try {
          const response = await fetch(url, {
            headers: {
              Accept: "application/json"
            }
          })

          if (response.redirected) {
            throw new Error("Unexpected redirect")
          }

          if (!response.ok) {
            throw new Error(`HTTP error: ${response.status}`)
          }

          const contentType = response.headers.get("content-type")

          if (!contentType?.includes("application/json")) {
            throw new Error("Invalid response content type")
          }

          const dailyProfitLosses = await response.json()

          const events = Object.entries(dailyProfitLosses).map(
            ([date, profitLoss]) => ({
              title: this.formatProfitLoss(profitLoss),
              start: date,
              allDay: true,
              classNames: [
                "daily-profit-loss",
                this.profitLossColor(profitLoss)
              ]
            })
          )

          this.hideError()
          successCallback(events)
        } catch (error) {
          console.error("日別決済損益の取得に失敗しました", error)
          this.showError("決済損益の取得に失敗しました。ページを再読み込みしてください。")
          failureCallback(error)
        }
      }
    })

    this.calendar.render()
  }

  disconnect() {
    this.calendar?.destroy()
    this.calendar = null
  }

  openDailyProfitLossDetail(date) {
    const url = this.dailyProfitLossDetailUrlValue.replace("DATE", date)
    window.location.assign(url)
  }

  formatProfitLoss(profitLoss) {
    const value = String(profitLoss)
    const isNegative = value.startsWith("-")
    const absoluteValue = value.replace(/^-/, "")

    const [integerPart, decimalPart = ""] = absoluteValue.split(".")

    const formattedInteger = integerPart.replace(
      /\B(?=(\d{3})+(?!\d))/g,
      ","
    )

    const formattedDecimal = decimalPart.replace(/0+$/, "")

    const formattedValue = formattedDecimal
      ? `${formattedInteger}.${formattedDecimal}`
      : formattedInteger

    const isZero = /^0+(?:\.0+)?$/.test(absoluteValue)
    const sign = isZero ? "" : isNegative ? "-" : "+"

    return `${sign}${formattedValue}円`
  }

  profitLossColor(profitLoss) {
    const value = String(profitLoss)

    if (/^-?0+(?:\.0+)?$/.test(value)) {
      return "text-gray-600"
    }

    if (value.startsWith("-")) {
      return "text-red-600"
    }

    return "text-green-600"
  }

  showError(message) {
    this.errorTarget.textContent = message
    this.errorTarget.classList.remove("hidden")
  }

  hideError() {
    this.errorTarget.textContent = ""
    this.errorTarget.classList.add("hidden")
  }
}
