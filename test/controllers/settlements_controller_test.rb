require "test_helper"

class SettlementsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @position = positions(:one)

    @valid_params = {
      settlement_date: "2026-12-10",
      settlement_price: "2700.50",
      quantity: "0.03",
      profit_loss: "3000"
    }
  end

  test "should get new for own position" do
    log_in

    get new_position_settlement_path(@position)

    assert_response :success
    assert_select "h1", text: "決済登録"
    assert_select "h2", text: "XAUUSD"
    assert_select "input[name='settlement[settlement_date]']"
    assert_select "input[name='settlement[settlement_price]']"
    assert_select "input[name='settlement[quantity]']"
    assert_select "input[name='settlement[profit_loss]']"
  end

  test "should create settlement with profit" do
    log_in

    assert_difference("@position.settlements.count", 1) do
      post position_settlements_path(@position), params: {
        settlement: @valid_params
      }
    end

    assert_response :see_other
    assert_redirected_to position_path(@position)
    assert_equal "決済を登録しました", flash[:notice]

    settlement = @position.settlements.find_by!(
      settlement_date: "2026-12-10"
    )

    assert_equal BigDecimal("3000"), settlement.profit_loss
    assert_equal BigDecimal("0.03"), settlement.quantity
    assert_equal BigDecimal("2700.50"), settlement.settlement_price
    assert_equal BigDecimal("0.02"), @position.reload.remaining_quantity
  end

  test "should create settlement with loss" do
    log_in

    assert_difference("@position.settlements.count", 1) do
      post position_settlements_path(@position), params: {
        settlement: @valid_params.merge(
          settlement_price: "2600",
          profit_loss: "-3000"
        )
      }
    end

    assert_redirected_to position_path(@position)

    settlement = @position.settlements.find_by!(
      settlement_date: "2026-12-10"
    )

    assert_equal BigDecimal("-3000"), settlement.profit_loss
  end

  test "should settle all remaining quantity" do
    log_in

    assert_difference("@position.settlements.count", 1) do
      post position_settlements_path(@position), params: {
        settlement: @valid_params.merge(quantity: "0.05")
      }
    end

    assert_redirected_to position_path(@position)
    assert_equal BigDecimal("0"), @position.reload.remaining_quantity

    follow_redirect!

    assert_select "a[href=?]",
                  new_position_settlement_path(@position),
                  count: 0
  end

  test "should not create settlement with blank params" do
    log_in

    assert_no_difference("Settlement.count") do
      post position_settlements_path(@position), params: {
        settlement: {
          settlement_date: "",
          settlement_price: "",
          quantity: "",
          profit_loss: ""
        }
      }
    end

    assert_response 422
    assert_select "h1", text: "決済登録"
  end

  test "should not create settlement exceeding remaining quantity" do
    log_in

    assert_no_difference("Settlement.count") do
      post position_settlements_path(@position), params: {
        settlement: @valid_params.merge(quantity: "0.06")
      }
    end

    assert_response 422
    assert_select "li", text: "決済数量が決済可能な数量を超えています"
    assert_equal BigDecimal("0.05"), @position.reload.remaining_quantity
  end

  test "should not create settlement before entry date" do
    log_in

    assert_no_difference("Settlement.count") do
      post position_settlements_path(@position), params: {
        settlement: @valid_params.merge(settlement_date: "2026-11-30")
      }
    end

    assert_response 422
    assert_select "li", text: "決済日は取引開始日以降の日付を入力してください"
  end

  test "should redirect new when not logged in" do
    get new_position_settlement_path(@position)

    assert_redirected_to login_path
  end

  test "should not create settlement when not logged in" do
    assert_no_difference("Settlement.count") do
      post position_settlements_path(@position), params: {
        settlement: @valid_params
      }
    end

    assert_redirected_to login_path
  end

  test "should not get new for other user's position" do
    log_in

    get new_position_settlement_path(positions(:two))

    assert_response :not_found
  end

  test "should not create settlement for other user's position" do
    log_in

    assert_no_difference("Settlement.count") do
      post position_settlements_path(positions(:two)), params: {
        settlement: @valid_params
      }
    end

    assert_response :not_found
  end

  test "should ignore submitted position id" do
    log_in

    other_position = positions(:two)

    assert_difference("@position.settlements.count", 1) do
      assert_no_difference("other_position.settlements.count") do
        post position_settlements_path(@position), params: {
          settlement: @valid_params.merge(
            position_id: other_position.id
          )
        }
      end
    end

    assert_redirected_to position_path(@position)
  end

  private

  def log_in
    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end
end
