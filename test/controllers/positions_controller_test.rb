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

  private

  def log_in
    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end
end
