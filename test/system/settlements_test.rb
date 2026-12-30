require "application_system_test_case"

class SettlementsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @position = positions(:one)

    visit login_path
    fill_in "メールアドレス", with: @user.email
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    assert_current_path calendar_path
    assert_selector '[data-calendar-target="calendar"][data-load-state="loaded"]'

    visit position_path(@position)

    assert_current_path position_path(@position)
    assert_selector "h1", exact_text: "ポジション詳細"
    assert_link "決済を登録する",
      href: new_position_settlement_path(@position)
  end

  test "should manage partial settlements through browser" do
    # 初期状態の確認
    assert_remaining_quantity "0.05"
    assert_total_profit_loss "3,000.0"
    assert_selector "tbody tr", count: 2

    # 1回目の追加決済
    register_settlement(
      date: "2026-12-10",
      price: "2700.50",
      quantity: "0.03",
      profit_loss: "3000"
    )

    assert_remaining_quantity "0.02"
    assert_total_profit_loss "6,000.0"
    assert_selector "tbody tr", count: 3
    assert_link "決済を登録する"

    # 2回目の追加決済
    register_settlement(
      date: "2026-12-11",
      price: "2630.50",
      quantity: "0.02",
      profit_loss: "-1000"
    )

    assert_remaining_quantity "0.0"
    assert_total_profit_loss "5,000.0"
    assert_selector "tbody tr", count: 4
    assert_no_link "決済を登録する"

    # 決済数量の編集
    within find("tbody tr", text: "2026/12/11") do
      click_link "編集"
    end

    assert_text "決済編集"

    fill_in "settlement_quantity", with: "0.01"
    click_button "更新する"

    assert_current_path position_path(@position)
    assert_text "決済を更新しました"
    assert_remaining_quantity "0.01"
    assert_total_profit_loss "5,000.0"
    assert_link "決済を登録する"

    # 削除のキャンセル
    dismiss_confirm "この決済情報を削除しますか？" do
      within find("tbody tr", text: "2026/12/11") do
        click_link "削除"
      end
    end

    assert_selector "tbody tr", count: 4
    assert_remaining_quantity "0.01"
    assert_total_profit_loss "5,000.0"

    # 決済の削除
    accept_confirm "この決済情報を削除しますか？" do
      within find("tbody tr", text: "2026/12/11") do
        click_link "削除"
      end
    end

    assert_text "決済を削除しました"
    assert_current_path position_path(@position)
    assert_no_selector "tbody tr", text: "2026/12/11"
    assert_selector "tbody tr", count: 3
    assert_remaining_quantity "0.02"
    assert_total_profit_loss "6,000.0"
    assert_link "決済を登録する"
  end

  private

  def register_settlement(date:, price:, quantity:, profit_loss:)
    assert_current_path position_path(@position)
    assert_selector "h1", exact_text: "ポジション詳細"

    find_link(
      "決済を登録する",
      href: new_position_settlement_path(@position)
    ).click

    assert_current_path new_position_settlement_path(@position), wait: 10
    assert_selector "h1", exact_text: "決済登録"

    fill_in "settlement_settlement_date", with: Date.iso8601(date)
    fill_in "settlement_settlement_price", with: price
    fill_in "settlement_quantity", with: quantity
    fill_in "settlement_profit_loss", with: profit_loss

    click_button "登録する"

    assert_current_path position_path(@position)
    assert_text "決済を登録しました"
  end

  def assert_remaining_quantity(expected)
    within find("dt", exact_text: "残りの保有数量").find(:xpath, "..") do
      assert_selector "dd", exact_text: expected
    end
  end

  def assert_total_profit_loss(expected)
    within find("span", exact_text: "確定損益の合計").find(:xpath, "..") do
      assert_selector "span", exact_text: "#{expected}円"
    end
  end
end
