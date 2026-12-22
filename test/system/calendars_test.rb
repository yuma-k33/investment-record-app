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

  private

  def assert_calendar_month(date)
    assert_selector ".fc-toolbar-title",
      exact_text: "#{date.year}年#{date.month}月"
  end
end
