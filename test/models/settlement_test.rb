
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
end
