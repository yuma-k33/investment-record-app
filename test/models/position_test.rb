
require "test_helper"

class PositionTest < ActiveSupport::TestCase
  setup do
    @position = positions(:one)
  end

  test "複数の決済データを取得できる" do
    assert_equal 2, @position.settlements.count
    assert_includes @position.settlements, settlements(:one)
    assert_includes @position.settlements, settlements(:two)
  end

  test "他のポジションの決済データは含まれない" do
    assert_not_includes @position.settlements, settlements(:three)
  end

  test "決済データが存在しないポジションも取得できる" do
    assert_empty positions(:three).settlements
  end

  test "ポジションを削除すると関連する決済データも削除される" do
    settlement_one_id = settlements(:one).id
    settlement_two_id = settlements(:two).id
    settlement_three_id = settlements(:three).id

    assert_difference "Position.count", -1 do
      assert_difference "Settlement.count", -2 do
        @position.destroy!
      end
    end

    assert_not Settlement.exists?(settlement_one_id)
    assert_not Settlement.exists?(settlement_two_id)
    assert Settlement.exists?(settlement_three_id)
  end

  test "決済済み数量を正しく集計できる" do
    assert_equal BigDecimal("0.05"), @position.settled_quantity
  end

  test "確定損益の合計を正しく集計できる" do
    assert_equal BigDecimal("3000"), @position.total_profit_loss
  end

  test "決済データがない場合の確定損益は0になる" do
    position = positions(:three)

    assert_equal BigDecimal("0"), position.total_profit_loss
  end

  test "確定損益の合計がマイナスの場合も正しく集計できる" do
    @position.settlements.create!(
      settlement_date: "2026-12-06",
      settlement_price: 2600,
      quantity: "0.02",
      profit_loss: -5000
    )

    assert_equal BigDecimal("-2000"), @position.total_profit_loss
  end

  test "残りの保有数量を正しく算出できる" do
    assert_equal BigDecimal("0.05"), @position.remaining_quantity
  end

  test "決済データがない場合の決済済み数量は0になる" do
    position = positions(:three)

    assert_equal BigDecimal("0"), position.settled_quantity
  end

  test "決済データがない場合は取得数量がそのまま残る" do
    position = positions(:three)

    assert_equal BigDecimal("0.01"), position.remaining_quantity
  end

  test "全数量を決済した場合は残りの保有数量が0になる" do
    @position.settlements.create!(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    assert_equal BigDecimal("0.10"), @position.settled_quantity
    assert_equal BigDecimal("0"), @position.remaining_quantity
  end

    test "取得数量を決済済み数量未満には変更できない" do
    assert_not @position.update(quantity: "0.04")

    assert_includes @position.errors.full_messages,
                    "数量は決済済み数量以上にしてください"

    assert_equal BigDecimal("0.10"), @position.reload.quantity
  end

  test "取得数量を決済済み数量と同じ値に変更できる" do
    assert @position.update(quantity: "0.05")

    assert_equal BigDecimal("0.05"), @position.reload.quantity
    assert_equal BigDecimal("0"), @position.remaining_quantity
  end

  test "決済済み数量を下回らなければ取得数量を減らせる" do
    assert @position.update(quantity: "0.08")

    assert_equal BigDecimal("0.08"), @position.reload.quantity
    assert_equal BigDecimal("0.03"), @position.remaining_quantity
  end

  test "取得数量を増やすことができる" do
    assert @position.update(quantity: "0.15")

    assert_equal BigDecimal("0.15"), @position.reload.quantity
    assert_equal BigDecimal("0.10"), @position.remaining_quantity
  end

  test "決済データがないポジションの取得数量を変更できる" do
    position = positions(:three)

    assert position.update(quantity: "0.005")

    assert_equal BigDecimal("0.005"), position.reload.quantity
    assert_equal BigDecimal("0.005"), position.remaining_quantity
  end

    test "取引開始日を現在より前の日付に変更できる" do
    assert @position.update(entry_date: "2026-11-30")

    assert_equal Date.new(2026, 11, 30),
                 @position.reload.entry_date
  end

  test "最初の決済日より前であれば取引開始日を後ろに変更できる" do
    assert @position.update(entry_date: "2026-12-02")

    assert_equal Date.new(2026, 12, 2),
                 @position.reload.entry_date
  end

  test "取引開始日を最初の決済日と同じ日に変更できる" do
    assert @position.update(entry_date: "2026-12-03")

    assert_equal Date.new(2026, 12, 3),
                 @position.reload.entry_date
  end

  test "取引開始日を最初の決済日より後には変更できない" do
    assert_not @position.update(entry_date: "2026-12-04")

    assert_includes @position.errors.full_messages,
                    "取引開始日は最初の決済日以前にしてください"

    assert_equal Date.new(2026, 12, 1),
                 @position.reload.entry_date
  end

  test "決済データがないポジションの取引開始日を変更できる" do
    position = positions(:three)

    assert position.update(entry_date: "2026-12-10")

    assert_equal Date.new(2026, 12, 10),
                 position.reload.entry_date
  end

  test "未決済のポジションは保有中と判定される" do
    position = positions(:three)
    today = Date.new(2026, 12, 27)

    assert_not position.closed?
    assert_equal today, position.holding_end_date(today: today)
  end

  test "分割決済後も残り数量があれば保有中と判定される" do
    today = Date.new(2026, 12, 27)

    assert_not @position.closed?
    assert_equal today, @position.holding_end_date(today: today)
  end

  test "全決済済みの場合は最後の決済日が保有終了日になる" do
    @position.settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    assert @position.closed?
    assert_equal Date.new(2026, 12, 10),
                 @position.holding_end_date
  end

  test "決済データを事前取得した場合も保有数量を正しく算出できる" do
    position = Position.includes(:settlements).find(@position.id)

    assert position.settlements.loaded?
    assert_equal BigDecimal("0.05"), position.settled_quantity
    assert_not position.closed?
  end

  test "決済データを事前取得した全決済済みポジションの終了日を取得できる" do
    @position.settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    position = Position.includes(:settlements).find(@position.id)

    assert position.closed?
    assert_equal Date.new(2026, 12, 10),
                 position.holding_end_date
  end
end
