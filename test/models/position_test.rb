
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
end
