require "application_system_test_case"

class CalendarsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)

    visit login_path
    fill_in "メールアドレス", with: @user.email
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    assert_current_path calendar_path
    assert_selector ".fc-dayGridMonth-view"

    @today = Date.iso8601(
      find(".fc-day-today")["data-date"]
    )
  end

  test "should display calendar after login" do
    assert_selector "h1", text: "カレンダー"
    assert_selector ".fc-header-toolbar", count: 1
    assert_calendar_month @today

    assert_selector ".fc-prev-button"
    assert_selector ".fc-next-button"
    assert_selector ".fc-today-button"

    assert_selector ".fc-day-today", count: 1
    assert_link "取引履歴"
    assert_link "＋ ポジション登録"
  end

  test "should navigate between months" do
    # 前月へ移動
    find(".fc-prev-button").click
    assert_calendar_month @today.prev_month

    # 当月へ移動
    find(".fc-next-button").click
    assert_calendar_month @today

    # 翌月へ移動
    find(".fc-next-button").click
    assert_calendar_month @today.next_month

    # 今日ボタンで当月へ戻る
    find(".fc-today-button").click
    assert_calendar_month @today
    assert_selector ".fc-day-today", count: 1
  end

  test "should display calendar again after navigation" do
    click_link "取引履歴"

    assert_current_path positions_path

    page.go_back

    assert_current_path calendar_path
    assert_selector ".fc-dayGridMonth-view", count: 1
    assert_selector ".fc-header-toolbar", count: 1
    assert_calendar_month @today

    # 再表示後も操作できることを確認
    find(".fc-next-button").click
    assert_calendar_month @today.next_month

    find(".fc-today-button").click
    assert_calendar_month @today
  end

  test "should display daily profit losses with correct colors" do
    month = @today.beginning_of_month

    fx_position = @user.positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    crypto_position = @user.positions.create!(
      asset_type: :crypto,
      symbol: "BTCUSD",
      side: :long,
      entry_date: month,
      entry_price: 95000,
      price_currency: "USD",
      quantity: 1,
      quantity_unit: "BTC"
    )

    other_position = users(:two).positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    create_calendar_settlement(fx_position, month + 9.days, 5000)
    create_calendar_settlement(crypto_position, month + 9.days, 3000)
    create_calendar_settlement(fx_position, month + 10.days, -2000)
    create_calendar_settlement(fx_position, month + 11.days, 1000)
    create_calendar_settlement(fx_position, month + 11.days, -1000)
    create_calendar_settlement(fx_position, month + 12.days, 1234.56)
    create_calendar_settlement(other_position, month + 13.days, 9999)

    visit calendar_path

    assert_calendar_month month

    assert_daily_profit_loss month + 9.days, "+8,000円", "text-green-600"
    assert_daily_profit_loss month + 10.days, "-2,000円", "text-red-600"
    assert_daily_profit_loss month + 11.days, "0円", "text-gray-600"
    assert_daily_profit_loss month + 12.days, "+1,234.56円", "text-green-600"

    within(".fc-daygrid-day[data-date='#{month + 13.days}']") do
      assert_no_selector ".daily-profit-loss"
    end

    within(".fc-daygrid-day[data-date='#{month + 14.days}']") do
      assert_no_selector ".daily-profit-loss"
    end
  end

  test "should display daily profit losses when navigating between months" do
    month = @today.beginning_of_month
    current_date = month + 14.days
    next_date = month.next_month + 14.days

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    create_calendar_settlement(position, current_date, 5000)
    create_calendar_settlement(position, next_date, -3000)

    visit calendar_path

    # 当月の損益を確認
    assert_calendar_month month
    assert_daily_profit_loss current_date, "+5,000円", "text-green-600"

    # 翌月の損益を確認
    find(".fc-next-button:not([disabled])").click
    assert_calendar_month month.next_month
    assert_daily_profit_loss next_date, "-3,000円", "text-red-600"

    # 決済がない日の表示を確認
    within(".fc-daygrid-day[data-date='#{next_date + 1.day}']") do
      assert_no_selector ".daily-profit-loss"
    end

    # 当月へ戻ったときの損益を確認
    find(".fc-prev-button:not([disabled])").click
    assert_calendar_month month
    assert_daily_profit_loss current_date, "+5,000円", "text-green-600"
  end

  test "should update daily profit losses after settlement changes" do
    month = @today.beginning_of_month
    date = @today

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    marker_layer = ".settlement-marker-layer[data-position-event-id='position-#{position.id}']"

    # 初期状態の確認
    visit calendar_path
    assert_calendar_month month

    within(".fc-daygrid-day[data-date='#{date}']") do
      assert_no_selector ".daily-profit-loss"
    end

    assert_no_selector "#{marker_layer} .settlement-marker"

    # 1回目の決済登録
    visit position_path(position)

    register_calendar_settlement(
      position,
      date: date,
      price: "151",
      quantity: "0.1",
      profit_loss: "5000"
    )

    first_settlement = position.settlements.find_by!(profit_loss: 5000)

    visit calendar_path
    assert_daily_profit_loss date, "+5,000円", "text-green-600"

    assert_selector settlement_marker_selector(first_settlement),
      class: "settlement-marker-profit"

    # 2回目の決済登録
    visit position_path(position)

    register_calendar_settlement(
      position,
      date: date,
      price: "149",
      quantity: "0.2",
      profit_loss: "-2000"
    )

    second_settlement = position.settlements.find_by!(profit_loss: -2000)

    visit calendar_path
    assert_daily_profit_loss date, "+3,000円", "text-green-600"

    assert_selector settlement_marker_selector(second_settlement),
      class: "settlement-marker-loss"

    assert_selector "#{marker_layer} .settlement-marker", count: 2

    # 2回目の決済を編集
    visit position_path(position)

    within find("tbody tr", text: "-2,000.0円") do
      click_link "編集"
    end

    assert_text "決済編集"

    fill_in "settlement_profit_loss", with: "8000"
    click_button "更新する"

    assert_current_path position_path(position)
    assert_text "決済を更新しました"

    visit calendar_path
    assert_daily_profit_loss date, "+13,000円", "text-green-600"

    assert_selector settlement_marker_selector(second_settlement),
      class: "settlement-marker-profit"

    assert_selector "#{marker_layer} .settlement-marker-profit", count: 2

    # 2回目の決済を削除
    visit position_path(position)

    accept_confirm "この決済情報を削除しますか？" do
      within find("tbody tr", text: "8,000.0円") do
        click_link "削除"
      end
    end

    assert_text "決済を削除しました"
    assert_current_path position_path(position)

    visit calendar_path
    assert_daily_profit_loss date, "+5,000円", "text-green-600"

    assert_selector settlement_marker_selector(first_settlement),
      class: "settlement-marker-profit"

    assert_no_selector settlement_marker_selector(second_settlement)
    assert_selector "#{marker_layer} .settlement-marker", count: 1

    # 最後の決済を削除
    visit position_path(position)

    accept_confirm "この決済情報を削除しますか？" do
      within find("tbody tr", text: "5,000.0円") do
        click_link "削除"
      end
    end

    assert_text "決済を削除しました"
    assert_current_path position_path(position)
    assert_no_selector "tbody tr", text: "5,000.0円"

    visit calendar_path
    assert_calendar_month month

    within(".fc-daygrid-day[data-date='#{date}']") do
      assert_no_selector ".daily-profit-loss"
    end

    assert_no_selector "#{marker_layer} .settlement-marker"
  end

  test "should open daily profit loss detail by clicking date" do
    month = @today.beginning_of_month
    date = month + 14.days

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    create_calendar_settlement(position, date, 5000)
    create_calendar_settlement(position, date, -2000)

    visit calendar_path

    assert_calendar_month month
    assert_daily_profit_loss date, "+3,000円", "text-green-600"

    within(".fc-daygrid-day[data-date='#{date}']") do
      find(".fc-daygrid-day-number").click
    end

    assert_current_path calendar_daily_profit_loss_path(date: date)
    assert_selector "h1", text: "日別決済損益詳細"
    assert_text date.strftime("%Y年%m月%d日")
    assert_selector "tbody tr", count: 2
    assert_selector "tbody td.text-green-600", exact_text: "5,000円"
    assert_selector "tbody td.text-red-600", exact_text: "-2,000円"
    assert_selector "p.text-green-600", exact_text: "+3,000円"

    click_link "カレンダーへ戻る"

    assert_current_path calendar_path
    assert_calendar_month month
    assert_daily_profit_loss date, "+3,000円", "text-green-600"
  end

  test "should open daily detail by clicking profit loss and empty date" do
    month = @today.beginning_of_month
    date = month + 19.days
    empty_date = date + 1.day

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "USDJPY",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    create_calendar_settlement(position, date, -3000)

    visit calendar_path

    assert_calendar_month month
    assert_daily_profit_loss date, "-3,000円", "text-red-600"

    within(".fc-daygrid-day[data-date='#{date}']") do
      find(".daily-profit-loss").click
    end

    assert_current_path calendar_daily_profit_loss_path(date: date)
    assert_selector "p.text-red-600", exact_text: "-3,000円"

    click_link "カレンダーへ戻る"

    assert_calendar_month month

    within(".fc-daygrid-day[data-date='#{empty_date}']") do
      assert_no_selector ".daily-profit-loss"
      find(".fc-daygrid-day-number").click
    end

    assert_current_path calendar_daily_profit_loss_path(date: empty_date)
    assert_text "この日の決済履歴はありません。"
    assert_selector "p.text-gray-600", exact_text: "0円"
    assert_no_selector "tbody tr"
  end

  test "should display open and closed position holding periods" do
    month = @today.beginning_of_month

    open_position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_OPEN",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    closed_position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_CLOSED",
      side: :long,
      entry_date: month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    closed_position.settlements.create!(
      settlement_date: month + 2.days,
      settlement_price: 151,
      quantity: 1,
      profit_loss: 5000
    )

    visit calendar_path
    assert_calendar_loaded

    assert_selector ".position-holding-period.position-open",
      text: open_position.symbol

    assert_selector ".position-holding-period.position-closed",
      text: closed_position.symbol

    within(".fc-daygrid-day[data-date='#{month}']") do
      assert_selector ".position-open", text: open_position.symbol
      assert_selector ".position-closed", text: closed_position.symbol
    end

    find(".position-open", text: open_position.symbol, match: :first).click

    assert_current_path calendar_path
  end

  test "should display separate holding periods for the same symbol" do
    month = @today.beginning_of_month

    2.times do
      @user.positions.create!(
        asset_type: :fx,
        symbol: "TEST_SAME",
        side: :long,
        entry_date: month,
        entry_price: 150,
        price_currency: "JPY",
        quantity: 1,
        quantity_unit: "lot"
      )
    end

    visit calendar_path
    assert_calendar_loaded

    within(".fc-daygrid-day[data-date='#{month}']") do
      assert_selector ".position-holding-period.position-open",
        text: "TEST_SAME", count: 2
    end
  end

  test "should not display other users holding periods" do
    users(:two).positions.create!(
      asset_type: :fx,
      symbol: "TEST_OTHER",
      side: :long,
      entry_date: @today.beginning_of_month,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    visit calendar_path
    assert_calendar_loaded

    assert_no_selector ".position-holding-period",
      text: "TEST_OTHER"
  end

  test "should display settlement markers with correct colors" do
    date = @today

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_MARKERS",
      side: :long,
      entry_date: date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    other_position = users(:two).positions.create!(
      asset_type: :fx,
      symbol: "TEST_OTHER_MARKERS",
      side: :long,
      entry_date: date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    profit = create_calendar_settlement(position, date, 5000)
    loss = create_calendar_settlement(position, date, -2000)
    zero = create_calendar_settlement(position, date, 0)
    other = create_calendar_settlement(other_position, date, 9999)

    visit calendar_path
    assert_calendar_loaded

    assert_selector settlement_marker_selector(profit),
      class: "settlement-marker-profit"

    assert_selector settlement_marker_selector(loss),
      class: "settlement-marker-loss"

    assert_selector settlement_marker_selector(zero),
      class: "settlement-marker-zero"

    within(".settlement-marker-layer[data-position-event-id='position-#{position.id}']") do
      within(".settlement-marker-group[data-date='#{date}']") do
        assert_selector ".settlement-marker", count: 3
      end
    end

    assert_no_selector settlement_marker_selector(other)

    assert_daily_profit_loss date, "+3,000円", "text-green-600"
  end

  test "should display settlement markers across months" do
    month = @today.beginning_of_month
    previous_date = month.prev_month.beginning_of_month + 14.days
    current_date = month

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_MONTH_MARKERS",
      side: :long,
      entry_date: previous_date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    previous = create_calendar_settlement(position, previous_date, 5000)
    current = create_calendar_settlement(position, current_date, -3000)

    visit calendar_path
    assert_calendar_month month

    assert_selector ".settlement-marker-group[data-date='#{current_date}'] #{settlement_marker_selector(current)}"

    find(".fc-prev-button:not([disabled])").click
    assert_calendar_month month.prev_month

    assert_selector ".settlement-marker-group[data-date='#{previous_date}'] #{settlement_marker_selector(previous)}"

    find(".fc-next-button:not([disabled])").click
    assert_calendar_month month

    assert_selector settlement_marker_selector(current),
      class: "settlement-marker-loss"
  end

  test "should display start and current points for open position" do
    start_date = @today - 14.days

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_OPEN_POINTS",
      side: :long,
      entry_date: start_date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    layer = ".settlement-marker-layer[data-position-event-id='position-#{position.id}']"

    visit calendar_path
    assert_calendar_loaded

    assert_selector "#{layer} .position-end-point[data-date='#{@today}']", count: 1
    assert_selector "#{layer} .position-period-line"

    assert_no_selector ".position-open .position-total-profit-loss"

    if start_date.month != @today.month
      find(".fc-prev-button:not([disabled])").click
      assert_calendar_month start_date
    end

    assert_selector "#{layer} .position-start-point[data-date='#{start_date}']", count: 1
  end

  test "should display holding periods and total profit loss across months" do
    month = @today.beginning_of_month
    start_date = month.prev_month.beginning_of_month + 7.days
    end_date = month

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_MONTH_PERIOD",
      side: :long,
      entry_date: start_date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    position.settlements.create!(
      settlement_date: start_date + 2.days,
      settlement_price: 151,
      quantity: 0.4,
      profit_loss: 5000
    )

    position.settlements.create!(
      settlement_date: end_date,
      settlement_price: 152,
      quantity: 0.6,
      profit_loss: 10000
    )

    layer = ".settlement-marker-layer[data-position-event-id='position-#{position.id}']"

    visit calendar_path
    assert_calendar_month month

    assert_selector "#{layer} .position-end-point[data-date='#{end_date}']", count: 1
    assert_no_selector "#{layer} .position-start-point"

    assert_selector ".position-total-profit-loss.text-green-600[data-date='#{end_date}']",
      exact_text: "+15,000円"

    find(".fc-prev-button:not([disabled])").click
    assert_calendar_month month.prev_month

    assert_selector "#{layer} .position-start-point[data-date='#{start_date}']", count: 1
    assert_selector "#{layer} .position-period-line", minimum: 3

    find(".fc-next-button:not([disabled])").click
    assert_calendar_month month

    assert_selector "#{layer} .position-end-point[data-date='#{end_date}']", count: 1

    assert_selector ".position-total-profit-loss.text-green-600[data-date='#{end_date}']",
      exact_text: "+15,000円"
  end

  test "should display holding period closed on the same day" do
    date = @today

    position = @user.positions.create!(
      asset_type: :fx,
      symbol: "TEST_SAME_DAY",
      side: :long,
      entry_date: date,
      entry_price: 150,
      price_currency: "JPY",
      quantity: 1,
      quantity_unit: "lot"
    )

    settlement = position.settlements.create!(
      settlement_date: date,
      settlement_price: 149,
      quantity: 1,
      profit_loss: -3000
    )

    layer = ".settlement-marker-layer[data-position-event-id='position-#{position.id}']"

    visit calendar_path
    assert_calendar_loaded

    assert_selector "#{layer} .position-start-point.position-end-point[data-date='#{date}']",
      count: 1

    assert_selector settlement_marker_selector(settlement),
      class: "settlement-marker-loss"

    assert_selector ".position-total-profit-loss.text-red-600[data-date='#{date}']",
      exact_text: "-3,000円"
  end

  private

  def settlement_marker_selector(settlement)
    ".settlement-marker[data-settlement-id='#{settlement.id}']"
  end

  def assert_calendar_month(date)
    assert_selector ".fc-toolbar-title",
      exact_text: "#{date.year}年#{date.month}月"

    assert_calendar_loaded
  end

  def assert_calendar_loaded
    assert_selector '[data-calendar-target="calendar"][data-load-state="loaded"]'
  end

  def create_calendar_settlement(position, date, profit_loss)
    position.settlements.create!(
      settlement_date: date,
      settlement_price: position.entry_price,
      quantity: 0.1,
      profit_loss: profit_loss
    )
  end

  def assert_daily_profit_loss(date, amount, color)
    assert_calendar_loaded

    within(".fc-daygrid-day[data-date='#{date}']") do
      assert_selector ".daily-profit-loss", count: 1

      assert_selector ".daily-profit-loss.#{color} .fc-event-title",
        exact_text: amount
    end
  end

  def register_calendar_settlement(position, date:, price:, quantity:, profit_loss:)
    click_link "決済を登録する"

    assert_text "決済登録"

    fill_in "settlement_settlement_date", with: date
    fill_in "settlement_settlement_price", with: price
    fill_in "settlement_quantity", with: quantity
    fill_in "settlement_profit_loss", with: profit_loss

    click_button "登録する"

    assert_current_path position_path(position)
    assert_text "決済を登録しました"
  end
end
