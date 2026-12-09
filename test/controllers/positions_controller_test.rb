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

  private

  def log_in
    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end
end
