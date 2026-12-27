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
    dailyProfitLossDetailUrl: String,
    positionHoldingPeriodsUrl: String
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
        if (info.event.classNames.includes("daily-profit-loss")) {
          this.openDailyProfitLossDetail(info.event.startStr)
        }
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

        try {
          const [dailyProfitLosses, holdingPeriods] = await Promise.all([
            this.fetchCalendarData(
              this.dailyProfitLossesUrlValue,
              startDate,
              endDate
            ),
            this.fetchCalendarData(
              this.positionHoldingPeriodsUrlValue,
              startDate,
              endDate
            )
          ])

          const profitLossEvents = Object.entries(dailyProfitLosses).map(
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

          const holdingPeriodEvents = holdingPeriods.map((position) => ({
            id: `position-${position.id}`,
            title: position.symbol,
            start: position.start_date,
            end: this.nextDate(position.end_date),
            allDay: true,
            classNames: [
              "position-holding-period",
              position.closed ? "position-closed" : "position-open"
            ]
          }))

          this.hideError()
          successCallback([...profitLossEvents, ...holdingPeriodEvents])
        } catch (error) {
          console.error("カレンダーデータの取得に失敗しました", error)
          this.showError("カレンダーデータの取得に失敗しました。ページを再読み込みしてください。")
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

  async fetchCalendarData(path, startDate, endDate) {
    const url = new URL(path, window.location.origin)

    url.searchParams.set("start", startDate)
    url.searchParams.set("end", endDate)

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

    return response.json()
  }

  nextDate(date) {
    const next = new Date(`${date}T00:00:00Z`)
    next.setUTCDate(next.getUTCDate() + 1)

    return next.toISOString().slice(0, 10)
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
