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
      eventDidMount: (info) => {
        if (info.event.classNames.includes("position-holding-period")) {
          this.scheduleSettlementMarkers()
        }
      },
      datesSet: () => {
        this.scheduleSettlementMarkers()
      },
      windowResize: () => {
        this.scheduleSettlementMarkers()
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
            ],
            extendedProps: {
              settlements: position.settlements,
              closed: position.closed,
              endDate: position.end_date,
              totalProfitLoss: position.total_profit_loss
            }
          }))

          this.hideError()
          successCallback([...profitLossEvents, ...holdingPeriodEvents])
        } catch (error) {
          console.error("カレンダーデータの取得に失敗しました", error)
          this.showError("カレンダーデータの取得に失敗しました。ページを再読み込みしてください。")
          failureCallback(error)
        }
      },
      eventContent: (info) => {
        if (!info.event.classNames.includes("position-holding-period")) {
          return true
        }

        const title = document.createElement("div")
        title.className = "fc-event-title"
        title.textContent = info.event.title
        title.title = info.event.title

        const markerLayer = document.createElement("div")
        markerLayer.className = "settlement-marker-layer"
        markerLayer.dataset.positionEventId = info.event.id

        const summary = document.createElement("div")
        summary.className = "position-profit-loss-summary"

        return { domNodes: [title, markerLayer, summary] }
      }
    })

    this.calendar.render()
  }

  disconnect() {
    cancelAnimationFrame(this.markerFrame)
    this.calendar?.destroy()
    this.calendar = null
  }

  scheduleSettlementMarkers() {
    cancelAnimationFrame(this.markerFrame)

    this.markerFrame = requestAnimationFrame(() => {
      this.renderSettlementMarkers()
    })
  }

  renderSettlementMarkers() {
    if (!this.calendar) return

    const layers = this.calendarTarget.querySelectorAll(
      ".settlement-marker-layer"
    )

    layers.forEach((layer) => {
      layer.replaceChildren()

      const event = this.calendar.getEventById(
        layer.dataset.positionEventId
      )

      if (!event) return

      const bar = layer.closest(".position-holding-period")
      const week = layer.closest(".fc-daygrid-body tr")

      if (!bar || !week) return

      const summary = bar.querySelector(".position-profit-loss-summary")

      if (summary) {
        summary.replaceChildren()
      }

      const barRect = bar.getBoundingClientRect()
      const layerRect = layer.getBoundingClientRect()

      if (layerRect.width <= 0) return

      const line = document.createElement("div")
      line.className = "position-period-line"
      layer.appendChild(line)

      const days = week.querySelectorAll(".fc-daygrid-day[data-date]")

      days.forEach((day) => {
        const date = day.dataset.date
        const dayRect = day.getBoundingClientRect()
        const center = dayRect.left + dayRect.width / 2

        if (date < event.startStr || date >= event.endStr) return
        if (center < barRect.left || center > barRect.right) return

        const offset = center - layerRect.left

        const isStart = date === event.startStr
        const isEnd = date === event.extendedProps.endDate

        if (isStart) {
          line.style.left = `${offset}px`
        }

        if (isEnd) {
          line.style.right = `${layerRect.width - offset}px`
        }

        if (isStart || isEnd) {
          const point = document.createElement("span")

          point.className = [
            "position-period-point",
            isStart ? "position-start-point" : "",
            isEnd ? "position-end-point" : ""
          ].filter(Boolean).join(" ")

          point.style.left = `${offset}px`
          point.dataset.date = date

          point.title = isStart && isEnd
            ? event.extendedProps.closed
              ? `開始日・終了日: ${date}`
              : `開始日・保有中: ${date}`
            : isStart
              ? `開始日: ${date}`
              : event.extendedProps.closed
                ? `終了日: ${date}`
                : `保有中: ${date}`

          point.setAttribute("aria-label", point.title)

          layer.appendChild(point)
        }

        if (isEnd && event.extendedProps.closed && summary) {
          const profitLoss = event.extendedProps.totalProfitLoss

          const amount = document.createElement("span")

          amount.className = [
            "position-total-profit-loss",
            this.profitLossColor(profitLoss)
          ].join(" ")

          amount.dataset.date = date
          amount.textContent = this.formatProfitLoss(profitLoss)
          amount.title = `確定損益合計: ${amount.textContent}`
          amount.style.width = `${dayRect.width}px`

          summary.appendChild(amount)
        }

        const settlements = (event.extendedProps.settlements || [])
          .filter((settlement) => settlement.settlement_date === date)

        if (settlements.length === 0) return

        const group = document.createElement("div")
        group.className = "settlement-marker-group"
        group.style.left = `${offset}px`
        group.dataset.date = date
        group.style.maxWidth = `${Math.max(0, dayRect.width - 6)}px`

        settlements.forEach((settlement) => {
          const marker = document.createElement("span")

          marker.className = [
            "settlement-marker",
            this.settlementMarkerColor(settlement.profit_loss)
          ].join(" ")

          marker.dataset.settlementId = settlement.id
          marker.title = `${date} ${this.formatProfitLoss(settlement.profit_loss)}`
          marker.setAttribute("aria-label", marker.title)

          group.appendChild(marker)
        })

        layer.appendChild(group)
      })
    })
  }

  settlementMarkerColor(profitLoss) {
    const color = this.profitLossColor(profitLoss)

    if (color === "text-gray-600") {
      return "settlement-marker-zero"
    }

    if (color === "text-red-600") {
      return "settlement-marker-loss"
    }

    return "settlement-marker-profit"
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
