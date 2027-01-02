
require "test_helper"

class SettlementTest < ActiveSupport::TestCase
  setup do
    @settlement = settlements(:one)
  end

  test "正常な決済データを保存できる" do
    assert @settlement.save
  end

  test "紐づくポジションを取得できる" do
    assert_equal positions(:one), @settlement.position
  end

  test "ポジションがない場合は保存できない" do
    @settlement.position = nil

    assert_not @settlement.save
    assert @settlement.errors[:position].present?
  end

  test "決済日が空欄の場合は保存できない" do
    @settlement.settlement_date = nil

    assert_not @settlement.save
    assert @settlement.errors[:settlement_date].present?
  end

  test "決済価格が空欄の場合は保存できない" do
    @settlement.settlement_price = nil

    assert_not @settlement.save
    assert @settlement.errors[:settlement_price].present?
  end

  test "決済数量が空欄の場合は保存できない" do
    @settlement.quantity = nil

    assert_not @settlement.save
    assert @settlement.errors[:quantity].present?
  end

  test "決済損益が空欄の場合は保存できない" do
    @settlement.profit_loss = nil

    assert_not @settlement.save
    assert @settlement.errors[:profit_loss].present?
  end

  test "決済価格が0以下の場合は保存できない" do
    [ 0, -1 ].each do |value|
      @settlement.settlement_price = value

      assert_not @settlement.save
      assert @settlement.errors[:settlement_price].present?
    end
  end

  test "決済数量が0以下の場合は保存できない" do
    [ 0, -1 ].each do |value|
      @settlement.quantity = value

      assert_not @settlement.save
      assert @settlement.errors[:quantity].present?
    end
  end

  test "決済価格に数値以外は保存できない" do
    @settlement.settlement_price = "abc"

    assert_not @settlement.save
    assert @settlement.errors[:settlement_price].present?
  end

  test "決済数量に数値以外は保存できない" do
    @settlement.quantity = "abc"

    assert_not @settlement.save
    assert @settlement.errors[:quantity].present?
  end

  test "決済損益に数値以外は保存できない" do
    @settlement.profit_loss = "abc"

    assert_not @settlement.save
    assert @settlement.errors[:profit_loss].present?
  end

  test "プラスの決済損益を保存できる" do
    @settlement.profit_loss = 5000

    assert @settlement.save
  end

  test "マイナスの決済損益を保存できる" do
    @settlement.profit_loss = -2000

    assert @settlement.save
  end

  test "0の決済損益を保存できる" do
    @settlement.profit_loss = 0

    assert @settlement.save
  end

  test "決済数量のエラーメッセージが日本語で表示される" do
    @settlement.quantity = 0
    @settlement.valid?

    assert_includes @settlement.errors.full_messages,
                    "決済数量は0より大きい値を入力してください"
  end

    test "残りの保有数量以内の決済を保存できる" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.03",
      profit_loss: 3000
    )

    assert_difference "Settlement.count", 1 do
      assert settlement.save
    end
  end

  test "残りの保有数量と同じ数量の決済を保存できる" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    assert_difference "Settlement.count", 1 do
      assert settlement.save
    end

    assert_equal BigDecimal("0"), settlement.position.remaining_quantity
  end

  test "残りの保有数量を超える決済は保存できない" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.06",
      profit_loss: 6000
    )

    assert_no_difference "Settlement.count" do
      assert_not settlement.save
    end

    assert_includes settlement.errors.full_messages,
                    "決済数量が決済可能な数量を超えています"
  end

  test "複数回の分割決済を保存できる" do
    position = positions(:one)

    assert_difference "Settlement.count", 2 do
      position.settlements.create!(
        settlement_date: "2026-12-06",
        settlement_price: 2700,
        quantity: "0.02",
        profit_loss: 2000
      )

      position.settlements.create!(
        settlement_date: "2026-12-07",
        settlement_price: 2750,
        quantity: "0.03",
        profit_loss: 3000
      )
    end

    assert_equal 4, position.settlements.count
    assert_equal BigDecimal("0.10"), position.settled_quantity
    assert_equal BigDecimal("0"), position.remaining_quantity
  end

    test "取引開始日より前の決済は保存できない" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-11-30",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 1000
    )

    assert_no_difference "Settlement.count" do
      assert_not settlement.save
    end

    assert_includes settlement.errors.full_messages,
                    "決済日は取引開始日以降の日付を入力してください"
  end

  test "取引開始日と同日の決済を保存できる" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-12-01",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 1000
    )

    assert_difference "Settlement.count", 1 do
      assert settlement.save
    end
  end

  test "取引開始日より後の決済を保存できる" do
    settlement = positions(:one).settlements.build(
      settlement_date: "2026-12-02",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 1000
    )

    assert_difference "Settlement.count", 1 do
      assert settlement.save
    end
  end

  test "決済数量を変更せずに更新できる" do
    assert @settlement.update(profit_loss: 6000)

    assert_equal BigDecimal("0.03"), @settlement.reload.quantity
    assert_equal BigDecimal("6000"), @settlement.profit_loss
  end

  test "決済数量を減らすことができる" do
    assert @settlement.update(quantity: "0.01")

    assert_equal BigDecimal("0.01"), @settlement.reload.quantity
    assert_equal BigDecimal("0.07"), @settlement.position.remaining_quantity
  end

  test "自身の決済数量を二重集計せずに更新できる" do
    assert @settlement.update(quantity: "0.06")

    assert_equal BigDecimal("0.06"), @settlement.reload.quantity
    assert_equal BigDecimal("0.02"), @settlement.position.remaining_quantity
  end

  test "決済可能な最大数量まで更新できる" do
    assert @settlement.update(quantity: "0.08")

    assert_equal BigDecimal("0.08"), @settlement.reload.quantity
    assert_equal BigDecimal("0"), @settlement.position.remaining_quantity
  end

  test "決済可能な数量を超える更新はできない" do
    assert_not @settlement.update(quantity: "0.09")

    assert_includes @settlement.errors.full_messages,
                    "決済数量が決済可能な数量を超えています"

    assert_equal BigDecimal("0.03"), @settlement.reload.quantity
  end

  test "取引開始日より前の決済日には更新できない" do
    assert_not @settlement.update(settlement_date: "2026-11-30")

    assert_includes @settlement.errors.full_messages,
                    "決済日は取引開始日以降の日付を入力してください"

    assert_equal Date.new(2026, 12, 3),
                 @settlement.reload.settlement_date
  end

  test "取引開始日と同じ決済日に更新できる" do
    assert @settlement.update(settlement_date: "2026-12-01")

    assert_equal Date.new(2026, 12, 1),
                 @settlement.reload.settlement_date
  end

  test "取引開始日より後の決済日に更新できる" do
    assert @settlement.update(settlement_date: "2026-12-06")

    assert_equal Date.new(2026, 12, 6),
                 @settlement.reload.settlement_date
  end

  test "取引開始日から決済日までの保有日数を算出できる" do
    @settlement.settlement_date = @settlement.position.entry_date + 10.days

    assert_equal 10, @settlement.holding_days
  end

  test "当日決済の保有日数は0日になる" do
    @settlement.settlement_date = @settlement.position.entry_date

    assert_equal 0, @settlement.holding_days
    assert_equal :short, @settlement.holding_period
  end

  test "保有日数に応じて短期中期長期に分類できる" do
    {
      0 => :short,
      1 => :short,
      2 => :short,
      3 => :medium,
      7 => :medium,
      13 => :medium,
      14 => :long,
      30 => :long,
      365 => :long
    }.each do |days, expected_period|
      @settlement.settlement_date = @settlement.position.entry_date + days.days

      assert_equal days, @settlement.holding_days
      assert_equal expected_period, @settlement.holding_period
    end
  end

  test "分割決済ごとに保有日数と保有期間を算出できる" do
    position = positions(:one)

    [
      [ 2, :short ],
      [ 7, :medium ],
      [ 14, :long ]
    ].each do |days, expected_period|
      settlement = position.settlements.create!(
        settlement_date: position.entry_date + days.days,
        settlement_price: 2700,
        quantity: "0.01",
        profit_loss: 1000
      )

      assert_equal days, settlement.holding_days
      assert_equal expected_period, settlement.holding_period
    end
  end

  test "決済日がない場合は保有期間を算出しない" do
    @settlement.settlement_date = nil

    assert_nil @settlement.holding_days
    assert_nil @settlement.holding_period
  end

  test "ポジションがない場合は保有期間を算出しない" do
    @settlement.position = nil

    assert_nil @settlement.holding_days
    assert_nil @settlement.holding_period
  end

  test "取引開始日がない場合は保有期間を算出しない" do
    @settlement.position.entry_date = nil

    assert_nil @settlement.holding_days
    assert_nil @settlement.holding_period
  end

  test "取引開始日より前の決済は保有期間を算出しない" do
    @settlement.settlement_date = @settlement.position.entry_date - 1.day

    assert_nil @settlement.holding_days
    assert_nil @settlement.holding_period
  end
end
