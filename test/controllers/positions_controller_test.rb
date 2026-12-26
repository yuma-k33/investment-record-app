require "test_helper"

class PositionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)

    @valid_params = {
      asset_type: "commodity",
      symbol: "XAUUSD",
      side: "long",
      entry_date: "2026-12-09",
      entry_price: "2650.50",
      price_currency: "USD",
      quantity: "0.1",
      quantity_unit: "lot"
    }
  end

  test "should get new when logged in" do
    log_in

    get new_position_path
    assert_response :success
  end

  test "should create position with valid params" do
    log_in

    assert_difference("Position.count", 1) do
      post positions_path, params: { position: @valid_params }
    end

    assert_redirected_to calendar_path

    position = @user.positions.find_by!(entry_date: "2026-12-09", symbol: "XAUUSD")
    assert_equal @user.id, position.user_id
    assert_equal "commodity", position.asset_type
  end

  test "should not create position with blank params" do
    log_in

    assert_no_difference("Position.count") do
      post positions_path, params: {
        position: { symbol: "" }
      }
    end

    assert_response 422
  end

  test "should not create position with invalid numbers" do
    log_in

    assert_no_difference("Position.count") do
      post positions_path, params: {
        position: @valid_params.merge(entry_price: 0, quantity: -1)
      }
    end

    assert_response 422
  end

  test "should redirect new when not logged in" do
    get new_position_path

    assert_redirected_to login_path
  end

  test "should not create position when not logged in" do
    assert_no_difference("Position.count") do
      post positions_path, params: { position: @valid_params }
    end

    assert_redirected_to login_path
  end

  test "should ignore submitted user id" do
    log_in

    assert_difference("@user.positions.count", 1) do
      assert_no_difference("users(:two).positions.count") do
        post positions_path, params: {
          position: @valid_params.merge(user_id: users(:two).id)
        }
      end
    end

    assert_redirected_to calendar_path
  end

  test "should get index when logged in" do
    log_in

    get positions_path

    assert_response :success
  end

  test "should display only own positions" do
    log_in

    get positions_path

    assert_select "tbody td", text: "XAUUSD"
    assert_select "tbody td", text: "BTCUSD"
    assert_select "tbody td", text: "USDJPY", count: 0
  end

  test "should display positions in descending entry date order" do
    log_in

    get positions_path

    assert_select "tbody tr", count: 2 do |rows|
      assert_select rows[0], "td", text: "BTCUSD"
      assert_select rows[1], "td", text: "XAUUSD"
    end
  end

  test "should redirect index when not logged in" do
    get positions_path

    assert_redirected_to login_path
  end

  test "should display message when no positions exist" do
    log_in
    @user.positions.destroy_all

    get positions_path

    assert_response :success
    assert_select "p", text: "まだポジションが登録されていません。"
  end

  test "should show own position" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success
    assert_select "h1", text: "ポジション詳細"
    assert_select "h2", text: "XAUUSD"
    assert_select "dd", text: "コモディティ"
    assert_select "dd", text: "Long"
    assert_select "dd", text: "2026/12/01"
    assert_select "dd", text: "2,650.5"
    assert_select "dd", text: "USD"
    assert_select "dd", text: "0.1"
    assert_select "dd", text: "lot"
  end

  test "should display settlement history on position details" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success
    assert_select "h2", text: "決済履歴"

    assert_select "tbody tr", count: 2 do |rows|
      assert_select rows[0], "td", text: "2026/12/03"
      assert_select rows[0], "td", text: "2,700.5 USD"
      assert_select rows[0], "td", text: "0.03 lot"
      assert_select rows[0], "td", text: "5,000.0円"

      assert_select rows[1], "td", text: "2026/12/05"
      assert_select rows[1], "td", text: "2,630.5 USD"
      assert_select rows[1], "td", text: "0.02 lot"
      assert_select rows[1], "td", text: "-2,000.0円"
    end
  end

  test "should display settlement profit loss with appropriate colors" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success
    assert_select "td.text-green-600", text: "5,000.0円"
    assert_select "td.text-red-600", text: "-2,000.0円"
  end

  test "should display negative total profit loss in red" do
    log_in
    position = positions(:one)

    position.settlements.create!(
      settlement_date: "2026-12-06",
      settlement_price: 2600,
      quantity: "0.02",
      profit_loss: -5000
    )

    get position_path(position)

    assert_response :success
    assert_select "span.text-red-600", text: "-2,000.0円"
  end

  test "should hide settlement registration link when fully settled" do
    log_in
    position = positions(:one)

    position.settlements.create!(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    get position_path(position)

    assert_response :success
    assert_select "dd", text: "0.0"
    assert_select "a[href=?]",
                  new_position_settlement_path(position),
                  count: 0
  end

  test "should display settled and remaining quantities" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success
    assert_select "dt", text: "初期数量"
    assert_select "dt", text: "決済済み数量"
    assert_select "dt", text: "残りの保有数量"
    assert_select "dd", text: "0.1", count: 1
    assert_select "dd", text: "0.05", count: 2
  end

  test "should display total profit loss" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success
    assert_select "span", text: "確定損益の合計"
    assert_select "span.text-green-600", text: "3,000.0円"
  end

  test "should display message when no settlements exist" do
    log_in
    position = positions(:three)

    get position_path(position)

    assert_response :success
    assert_select "p", text: "まだ決済履歴がありません"
    assert_select "tbody tr", count: 0
    assert_select "span.text-gray-600", text: "0.0円"
  end

  test "should not show other user's position" do
    log_in

    get position_path(positions(:two))

    assert_response :not_found
  end

  test "should redirect show when not logged in" do
    get position_path(positions(:one))

    assert_redirected_to login_path
  end

  test "should not show nonexistent position" do
    log_in

    get position_path(Position.maximum(:id) + 1)

    assert_response :not_found
  end

  test "should display links to position details" do
    log_in

    get positions_path

    assert_select "a[href=?]", position_path(positions(:one)), text: "XAUUSD"
    assert_select "a[href=?]", position_path(positions(:three)), text: "BTCUSD"
  end

  test "should display link back to positions index" do
    log_in

    get position_path(positions(:one))

    assert_select "a[href=?]", positions_path, text: "取引履歴へ戻る"
  end

    test "should get edit for own position" do
    log_in
    position = positions(:one)

    get edit_position_path(position)

    assert_response :success
    assert_select "h1", text: "ポジション編集"
    assert_select "input[name='position[symbol]'][value='XAUUSD']"
    assert_select "input[name='position[entry_date]'][value='2026-12-01']"
    assert_select "input[name='position[price_currency]'][value='USD']"
    assert_select "input[name='position[quantity_unit]'][value='lot']"
    assert_select "select[name='position[asset_type]'] option[value='commodity'][selected]"
    assert_select "select[name='position[side]'] option[value='long'][selected]"
    assert_select "input[type='submit'][value='更新する']"
  end

  test "should update own position with valid params" do
    log_in
    position = positions(:one)

    assert_no_difference("Position.count") do
      patch position_path(position), params: {
        position: { quantity: "0.2", entry_price: "2700" }
      }
    end

    assert_response :see_other
    assert_redirected_to position_path(position)
    assert_equal "ポジションを更新しました", flash[:notice]
    assert_equal BigDecimal("0.2"), position.reload.quantity
    assert_equal BigDecimal("2700"), position.entry_price
  end

  test "should not update position with invalid params" do
    log_in
    position = positions(:one)
    original_quantity = position.quantity

    patch position_path(position), params: {
      position: { quantity: 0 }
    }

    assert_response 422
    assert_select "h1", text: "ポジション編集"
    assert_select "li", text: "数量は0より大きい値を入力してください"
    assert_equal original_quantity, position.reload.quantity
  end

  test "should not edit other user's position" do
    log_in

    get edit_position_path(positions(:two))

    assert_response :not_found
  end

  test "should not update other user's position" do
    log_in
    position = positions(:two)
    original_quantity = position.quantity

    patch position_path(position), params: {
      position: { quantity: "5" }
    }

    assert_response :not_found
    assert_equal original_quantity, position.reload.quantity
  end

  test "should redirect edit when not logged in" do
    get edit_position_path(positions(:one))

    assert_redirected_to login_path
  end

  test "should not update position when not logged in" do
    position = positions(:one)
    original_quantity = position.quantity

    patch position_path(position), params: {
      position: { quantity: "5" }
    }

    assert_redirected_to login_path
    assert_equal original_quantity, position.reload.quantity
  end

  test "should ignore submitted user id when updating" do
    log_in
    position = positions(:one)

    patch position_path(position), params: {
      position: {
        quantity: "0.3",
        user_id: users(:two).id
      }
    }

    assert_redirected_to position_path(position)
    assert_equal @user.id, position.reload.user_id
    assert_equal BigDecimal("0.3"), position.quantity
  end

  test "should display link to edit position" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_select "a[href=?]", edit_position_path(position), text: "編集する"
  end

  test "should display link back to position details" do
    log_in
    position = positions(:one)

    get edit_position_path(position)

    assert_select "a[href=?]", position_path(position), text: "ポジション詳細に戻る"
  end

    test "should get confirm delete for own position" do
    log_in
    position = positions(:one)

    assert_no_difference("Position.count") do
      get confirm_delete_position_path(position)
    end

    assert_response :success
    assert_select "h1", text: "ポジション削除確認"
    assert_select "h2", text: "XAUUSD"
    assert_select "dd", text: "コモディティ"
    assert_select "dd", text: "Long"
    assert_select "p", text: "このポジションに紐づく決済データもすべて削除されます。"
    assert_select "dd", text: "2026/12/01"
    assert Position.exists?(position.id)
  end

  test "should destroy own position" do
    log_in
    position = positions(:one)

    assert_difference("Position.count", -1) do
      delete position_path(position)
    end

    assert_response :see_other
    assert_redirected_to positions_path
    assert_equal "ポジションを削除しました", flash[:notice]
    assert_not Position.exists?(position.id)
  end

  test "should not confirm delete other user's position" do
    log_in

    get confirm_delete_position_path(positions(:two))

    assert_response :not_found
  end

  test "should not destroy other user's position" do
    log_in
    position = positions(:two)

    assert_no_difference("Position.count") do
      delete position_path(position)
    end

    assert_response :not_found
    assert Position.exists?(position.id)
  end

  test "should redirect confirm delete when not logged in" do
    get confirm_delete_position_path(positions(:one))

    assert_redirected_to login_path
  end

  test "should not destroy position when not logged in" do
    position = positions(:one)

    assert_no_difference("Position.count") do
      delete position_path(position)
    end

    assert_redirected_to login_path
    assert Position.exists?(position.id)
  end

  test "should display link to confirm delete position" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_select "a[href=?]", confirm_delete_position_path(position), text: "削除する"
  end

  test "should display cancel link on confirm delete page" do
    log_in
    position = positions(:one)

    get confirm_delete_position_path(position)

    assert_select "a[href=?]", position_path(position), text: "キャンセル"
  end

  test "should display edit links for settlements" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success

    position.settlements.each do |settlement|
      assert_select "a[href=?]",
                    edit_position_settlement_path(position, settlement),
                    text: "編集"
    end
  end

  test "should display settlement edit links when fully settled" do
    log_in
    position = positions(:one)

    settlements(:one).update!(quantity: "0.08")

    get position_path(position)

    assert_response :success
    assert_equal BigDecimal("0"), position.remaining_quantity

    assert_select "a[href=?]",
                  new_position_settlement_path(position),
                  count: 0

    position.settlements.each do |settlement|
      assert_select "a[href=?]",
                    edit_position_settlement_path(position, settlement),
                    text: "編集"
    end
  end

  test "should display settlement registration link after reducing settled quantity" do
    log_in
    position = positions(:one)
    settlement = settlements(:one)

    settlement.update!(quantity: "0.08")

    patch position_settlement_path(position, settlement), params: {
      settlement: { quantity: "0.04" }
    }

    assert_redirected_to position_path(position)
    assert_equal BigDecimal("0.04"), position.reload.remaining_quantity

    follow_redirect!

    assert_select "a[href=?]",
                  new_position_settlement_path(position)
  end

  test "should display delete links for settlements" do
    log_in
    position = positions(:one)

    get position_path(position)

    assert_response :success

    position.settlements.each do |settlement|
      assert_select "a[href=?][data-turbo-method='delete'][data-turbo-confirm=?]",
                    position_settlement_path(position, settlement),
                    "この決済情報を削除しますか？",
                    text: "削除"
    end
  end

  test "should display settlement delete links when fully settled" do
    log_in
    position = positions(:one)

    settlements(:one).update!(quantity: "0.08")

    get position_path(position)

    assert_response :success
    assert_equal BigDecimal("0"), position.remaining_quantity

    assert_select "a[href=?]",
                  new_position_settlement_path(position),
                  count: 0

    position.settlements.each do |settlement|
      assert_select "a[href=?][data-turbo-method='delete']",
                    position_settlement_path(position, settlement),
                    text: "削除"
    end
  end

  test "should display settlement registration link after destroying settlement" do
    log_in
    position = positions(:one)
    settlement = settlements(:one)

    settlement.update!(quantity: "0.08")

    assert_equal BigDecimal("0"), position.remaining_quantity

    delete position_settlement_path(position, settlement)

    assert_redirected_to position_path(position)
    assert_equal BigDecimal("0.08"), position.reload.remaining_quantity

    follow_redirect!

    assert_select "a[href=?]",
                  new_position_settlement_path(position),
                  text: "決済を登録する"

    assert_select "tbody tr", count: 1
    assert_select "span.text-red-600", text: "-2,000.0円"
  end

  private

  def log_in
    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end
end
