require "test_helper"

class SettlementsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @position = positions(:one)
    @settlement = settlements(:one)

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
    assert_select "label[for='settlement_profit_loss']", text: "決済損益（円）"
    assert_select "p", text: /日本円に換算した損益を入力してください。/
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

  test "should get edit for own settlement" do
    log_in

    get edit_position_settlement_path(@position, @settlement)

    assert_response :success
    assert_select "h1", text: "決済編集"
    assert_select "h2", text: "XAUUSD"
    assert_select "input[name='settlement[settlement_date]'][value='2026-12-03']"
    assert_select "input[name='settlement[settlement_price]'][value='2700.5']"
    assert_select "input[name='settlement[quantity]'][value='0.03']"
    assert_select "input[name='settlement[profit_loss]'][value='5000.0']"
    assert_select "label[for='settlement_profit_loss']", text: "決済損益（円）"
    assert_select "p", text: /日本円に換算した損益を入力してください。/
    assert_select "input[type='submit'][value='更新する']"
    assert_select "dd", text: "0.08 lot"
  end

  test "should update own settlement" do
    log_in

    assert_no_difference "Settlement.count" do
      patch position_settlement_path(@position, @settlement), params: {
        settlement: {
          settlement_date: "2026-12-04",
          settlement_price: "2800.50",
          quantity: "0.04",
          profit_loss: "8000"
        }
      }
    end

    assert_redirected_to position_path(@position)
    assert_equal "決済を更新しました", flash[:notice]

    @settlement.reload

    assert_equal Date.new(2026, 12, 4), @settlement.settlement_date
    assert_equal BigDecimal("2800.50"), @settlement.settlement_price
    assert_equal BigDecimal("0.04"), @settlement.quantity
    assert_equal BigDecimal("8000"), @settlement.profit_loss

    assert_equal BigDecimal("0.06"), @position.settled_quantity
    assert_equal BigDecimal("0.04"), @position.remaining_quantity
    assert_equal BigDecimal("6000"), @position.total_profit_loss
  end

  test "should not update settlement beyond available quantity" do
    log_in

    original_attributes = @settlement.attributes

    patch position_settlement_path(@position, @settlement), params: {
      settlement: {
        settlement_date: "2026-12-04",
        settlement_price: "2800.50",
        quantity: "0.09",
        profit_loss: "8000"
      }
    }

    assert_response :unprocessable_entity
    assert_select "h1", text: "決済編集"
    assert_select "li", text: "決済数量が決済可能な数量を超えています"
    assert_select "dd", text: "0.08 lot"
    assert_select "input[name='settlement[quantity]'][value='0.09']"

    assert_equal original_attributes, @settlement.reload.attributes
  end

  test "should not update settlement before entry date" do
    log_in

    original_attributes = @settlement.attributes

    patch position_settlement_path(@position, @settlement), params: {
      settlement: {
        settlement_date: "2026-11-30",
        settlement_price: "2800.50",
        quantity: "0.04",
        profit_loss: "8000"
      }
    }

    assert_response :unprocessable_entity
    assert_select "h1", text: "決済編集"
    assert_select "li", text: /取引開始日/
    assert_select "input[name='settlement[settlement_date]'][value='2026-11-30']"

    assert_equal original_attributes, @settlement.reload.attributes
  end

  test "should not update settlement with blank params" do
    log_in

    original_attributes = @settlement.attributes

    patch position_settlement_path(@position, @settlement), params: {
      settlement: {
        settlement_date: "",
        settlement_price: "",
        quantity: "",
        profit_loss: ""
      }
    }

    assert_response :unprocessable_entity
    assert_select "h1", text: "決済編集"
    assert_select "dd", text: "0.08 lot"

    assert_equal original_attributes, @settlement.reload.attributes
  end

  test "should not edit other user's settlement" do
    log_in

    other_position = positions(:two)
    other_settlement = settlements(:three)

    get edit_position_settlement_path(other_position, other_settlement)

    assert_response :not_found
  end

  test "should not update other user's settlement" do
    log_in

    other_position = positions(:two)
    other_settlement = settlements(:three)
    original_attributes = other_settlement.attributes

    patch position_settlement_path(other_position, other_settlement), params: {
      settlement: { profit_loss: "99999" }
    }

    assert_response :not_found
    assert_equal original_attributes, other_settlement.reload.attributes
  end

  test "should not edit settlement belonging to another position" do
    log_in

    another_position = positions(:three)

    get edit_position_settlement_path(another_position, @settlement)

    assert_response :not_found
  end

  test "should not update settlement belonging to another position" do
    log_in

    another_position = positions(:three)
    original_attributes = @settlement.attributes

    patch position_settlement_path(another_position, @settlement), params: {
      settlement: { profit_loss: "99999" }
    }

    assert_response :not_found
    assert_equal original_attributes, @settlement.reload.attributes
  end

  test "should redirect edit when not logged in" do
    get edit_position_settlement_path(@position, @settlement)

    assert_redirected_to login_path
  end

  test "should not update settlement when not logged in" do
    original_attributes = @settlement.attributes

    patch position_settlement_path(@position, @settlement), params: {
      settlement: { profit_loss: "99999" }
    }

    assert_redirected_to login_path
    assert_equal original_attributes, @settlement.reload.attributes
  end

  test "should ignore submitted position id when updating" do
    log_in

    other_position = positions(:two)

    patch position_settlement_path(@position, @settlement), params: {
      settlement: {
        profit_loss: "8000",
        position_id: other_position.id
      }
    }

    assert_response :see_other
    assert_redirected_to position_path(@position)

    @settlement.reload

    assert_equal @position.id, @settlement.position_id
    assert_equal BigDecimal("8000"), @settlement.profit_loss
  end

  test "should destroy own settlement" do
    log_in

    assert_no_difference("Position.count") do
      assert_difference("Settlement.count", -1) do
        delete position_settlement_path(@position, @settlement)
    end
  end

    assert_response :see_other
    assert_redirected_to position_path(@position)
    assert_equal "決済を削除しました", flash[:notice]

    assert_not Settlement.exists?(@settlement.id)
    assert Settlement.exists?(settlements(:two).id)
    assert Position.exists?(@position.id)

    assert_equal BigDecimal("0.02"), @position.reload.settled_quantity
    assert_equal BigDecimal("0.08"), @position.remaining_quantity
    assert_equal BigDecimal("-2000"), @position.total_profit_loss
  end

  test "should destroy last settlement without destroying position" do
    log_in

    settlements(:two).destroy!

    assert_no_difference("Position.count") do
      assert_difference("Settlement.count", -1) do
        delete position_settlement_path(@position, @settlement)
      end
    end

    assert_redirected_to position_path(@position)
    assert Position.exists?(@position.id)
    assert_equal 0, @position.reload.settlements.count
    assert_equal BigDecimal("0"), @position.settled_quantity
    assert_equal BigDecimal("0.1"), @position.remaining_quantity
    assert_equal BigDecimal("0"), @position.total_profit_loss

    follow_redirect!

    assert_select "p", text: "まだ決済履歴がありません"
    assert_select "span.text-gray-600", text: "0.0円"
  end

  test "should not destroy other user's settlement" do
    log_in

    other_position = positions(:two)
    other_settlement = settlements(:three)

    assert_no_difference("Settlement.count") do
      delete position_settlement_path(other_position, other_settlement)
    end

    assert_response :not_found
    assert Settlement.exists?(other_settlement.id)
  end

  test "should not destroy settlement belonging to another position" do
    log_in

    another_position = positions(:three)

    assert_no_difference("Settlement.count") do
      delete position_settlement_path(another_position, @settlement)
    end

    assert_response :not_found
    assert Settlement.exists?(@settlement.id)
  end

  test "should not destroy settlement when not logged in" do
    assert_no_difference("Settlement.count") do
      delete position_settlement_path(@position, @settlement)
    end

    assert_redirected_to login_path
    assert Settlement.exists?(@settlement.id)
  end

  private

  def log_in
    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end
end
