require "test_helper"

class HoldingPeriodProfitLossesControllerTest < ActionDispatch::IntegrationTest
  test "未ログインの場合はログイン画面へ遷移する" do
    get holding_period_profit_losses_path

    assert_redirected_to login_path
  end

  test "保有期間別の決済損益を表示できる" do
    login_as(users(:one))

    get holding_period_profit_losses_path

    assert_response :success
    assert_select "h1", text: "保有期間別の損益集計"

    assert_select "#short-profit-loss h2", text: "短期"
    assert_select "#short-profit-loss p.text-green-600", text: "+5,000円"

    assert_select "#medium-profit-loss h2", text: "中期"
    assert_select "#medium-profit-loss p.text-red-600", text: "-2,000円"

    assert_select "#long-profit-loss h2", text: "長期"
    assert_select "#long-profit-loss p.text-gray-600", text: "0円"

    assert_select "p.text-green-600", text: "+3,000円"
  end

  test "長期の決済損益を表示できる" do
    positions(:one).settlements.create!(
      settlement_date: "2026-12-15",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 10000
    )

    login_as(users(:one))

    get holding_period_profit_losses_path

    assert_response :success
    assert_select "#long-profit-loss p.text-green-600", text: "+10,000円"
    assert_select "p.text-green-600", text: "+13,000円"
  end

  test "決済データが存在しない場合は0円を表示する" do
    user = users(:one)
    user.settlements.each(&:destroy!)

    login_as(user)

    get holding_period_profit_losses_path

    assert_response :success
    assert_select "#short-profit-loss p.text-gray-600", text: "0円"
    assert_select "#medium-profit-loss p.text-gray-600", text: "0円"
    assert_select "#long-profit-loss p.text-gray-600", text: "0円"
    assert_select "p.text-gray-600", text: "0円", count: 4
  end

  test "他のユーザーの決済損益は集計されない" do
    positions(:two).settlements.create!(
      settlement_date: "2026-12-05",
      settlement_price: 149,
      quantity: "0.1",
      profit_loss: 99999
    )

    login_as(users(:one))

    get holding_period_profit_losses_path, params: {
      user_id: users(:two).id
    }

    assert_response :success
    assert_select "#short-profit-loss p.text-green-600", text: "+5,000円"
    assert_select "p.text-green-600", text: "+3,000円"
    assert_select "p", text: "+99,999円", count: 0
  end

  test "小数を含む決済損益を正しく表示できる" do
    settlements(:one).update!(profit_loss: BigDecimal("5000.25"))

    login_as(users(:one))

    get holding_period_profit_losses_path

    assert_response :success
    assert_select "#short-profit-loss p.text-green-600", text: "+5,000.25円"
    assert_select "p.text-green-600", text: "+3,000.25円"
  end

  test "カレンダーと損益集計画面へのリンクが表示される" do
    login_as(users(:one))

    get calendar_path

    assert_response :success
    assert_select "a[href=?]", holding_period_profit_losses_path, text: "損益集計"

    get holding_period_profit_losses_path

    assert_response :success
    assert_select "a[href=?]", calendar_path, text: "カレンダーへ戻る"
  end

  test "損益集計画面をキャッシュしない" do
    login_as(users(:one))

    get holding_period_profit_losses_path

    assert_response :success
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  private

  def login_as(user)
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end
end
