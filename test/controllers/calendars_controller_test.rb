require "test_helper"

class CalendarsControllerTest < ActionDispatch::IntegrationTest
  test "should redirect to login when not logged in" do
    get calendar_path

    assert_redirected_to login_path
  end

  test "should get calendar when logged in" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_path

    assert_response :success
    assert_select "h1", text: "カレンダー"
    assert_select 'div[data-controller="calendar"]', count: 1
    assert_select "a[href=?]", positions_path, text: "取引履歴"
    assert_select "a[href=?]", new_position_path, text: "＋ ポジション登録"
  end

  test "should get daily profit losses as json" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success
    assert_equal "application/json", response.media_type

    assert_equal({
      "2026-12-03" => "5000.0",
      "2026-12-05" => "-2000.0"
    }, response.parsed_body)
  end

  test "should return empty json when there are no settlements in period" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-11-01",
      end: "2026-12-01"
    }, as: :json

    assert_response :success
    assert_equal "application/json", response.media_type
    assert_equal({}, response.parsed_body)
  end

  test "should return zero when daily profit losses cancel each other out" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-03",
      settlement_price: 2600,
      quantity: 0.01,
      profit_loss: -5000
    )

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success
    assert_equal "0.0", response.parsed_body["2026-12-03"]
  end

  test "should sum multiple settlements on the same date" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-03",
      settlement_price: 2680,
      quantity: 0.01,
      profit_loss: 3000
    )

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success

    assert_equal({
      "2026-12-03" => "8000.0",
      "2026-12-05" => "-2000.0"
    }, response.parsed_body)
  end

  test "should sum profit losses across different asset types" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: 0.01,
      profit_loss: 4000
    )

    positions(:three).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: 3000
    )

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success
    assert_equal "7000.0", response.parsed_body["2026-12-10"]
  end

  test "should include start date and exclude end date" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-03",
      end: "2026-12-05"
    }, as: :json

    assert_response :success

    assert_equal({
      "2026-12-03" => "5000.0"
    }, response.parsed_body)
  end

  test "should preserve decimal precision of daily profit losses" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: 0.01,
      profit_loss: BigDecimal("1000.25")
    )

    positions(:three).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: BigDecimal("-200.10")
    )

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success
    assert_equal "800.15", response.parsed_body["2026-12-10"]
  end

  test "should redirect daily profit losses request when not logged in" do
    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_redirected_to login_path
  end

  test "should exclude other users daily profit losses" do
    user = users(:one)

    positions(:two).settlements.create!(
      settlement_date: "2026-12-05",
      settlement_price: 149,
      quantity: 0.1,
      profit_loss: 10000
    )

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success

    assert_equal({
      "2026-12-03" => "5000.0",
      "2026-12-05" => "-2000.0"
    }, response.parsed_body)
  end

  test "should ignore user id supplied in daily profit losses request" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01",
      user_id: users(:two).id
    }, as: :json

    assert_response :success

    assert_equal({
      "2026-12-03" => "5000.0",
      "2026-12-05" => "-2000.0"
    }, response.parsed_body)
  end

  test "should not cache daily profit losses response" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  test "should reject request without start date" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      end: "2027-01-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "日付の形式が正しくありません", response.parsed_body["error"]
  end

  test "should reject request without end date" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "日付の形式が正しくありません", response.parsed_body["error"]
  end

  test "should reject invalid date format" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026/12/01",
      end: "2027-01-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "日付の形式が正しくありません", response.parsed_body["error"]
  end

  test "should reject nonexistent date" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-02-30",
      end: "2026-03-31"
    }, as: :json

    assert_response :bad_request
    assert_equal "日付の形式が正しくありません", response.parsed_body["error"]
  end

  test "should reject array as date parameter" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: [ "2026-12-01" ],
      end: "2027-01-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "日付の形式が正しくありません", response.parsed_body["error"]
  end

  test "should reject same start and end dates" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2026-12-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "集計期間が正しくありません", response.parsed_body["error"]
  end

  test "should reject reversed date range" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2027-01-01",
      end: "2026-12-01"
    }, as: :json

    assert_response :bad_request
    assert_equal "集計期間が正しくありません", response.parsed_body["error"]
  end

  test "should accept date range of 62 days" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-02-01"
    }, as: :json

    assert_response :success

    assert_equal({
      "2026-12-03" => "5000.0",
      "2026-12-05" => "-2000.0"
    }, response.parsed_body)
  end

  test "should reject date range of 63 days" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_daily_profit_losses_path, params: {
      start: "2026-12-01",
      end: "2027-02-02"
    }, as: :json

    assert_response :bad_request
    assert_equal "集計期間が正しくありません", response.parsed_body["error"]
  end

  test "should display settlements for selected date" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_daily_profit_loss_path(date: "2026-12-03")

    assert_response :success
    assert_select "h1", text: "日別決済損益詳細"
    assert_select "p", text: "2026年12月03日"
    assert_select "tbody tr", count: 1
    assert_select "tbody a[href=?]", position_path(positions(:one)), text: "XAUUSD"
    assert_select "tbody td", text: "0.03 lot"
    assert_select "tbody td.text-green-600", text: "5,000円"
    assert_select "p.text-green-600", text: "+5,000円"
    assert_select "a[href=?]", calendar_path, text: "カレンダーへ戻る"
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  test "should display total profit loss across different positions" do
    positions(:one).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: 0.01,
      profit_loss: BigDecimal("1000.25")
    )

    positions(:three).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: BigDecimal("-200.10")
    )

    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_daily_profit_loss_path(date: "2026-12-10")

    assert_response :success
    assert_select "tbody tr", count: 2
    assert_select "tbody td", text: "XAUUSD"
    assert_select "tbody td", text: "BTCUSD"
    assert_select "tbody td.text-green-600", text: "1,000.25円"
    assert_select "tbody td.text-red-600", text: "-200.1円"
    assert_select "p.text-green-600", text: "+800.15円"
  end

  test "should display empty detail when there are no settlements" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_daily_profit_loss_path(date: "2026-12-20")

    assert_response :success
    assert_select "tbody tr", count: 0
    assert_select "p", text: "この日の決済履歴はありません。"
    assert_select "p.text-gray-600", text: "0円"
  end

  test "should exclude other users settlements from daily detail" do
    positions(:two).settlements.create!(
      settlement_date: "2026-12-05",
      settlement_price: 149,
      quantity: 0.1,
      profit_loss: 10000
    )

    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_daily_profit_loss_path(
      date: "2026-12-05",
      user_id: users(:two).id
    )

    assert_response :success
    assert_select "tbody tr", count: 1
    assert_select "tbody td", text: "USDJPY", count: 0
    assert_select "tbody td", text: "10,000円", count: 0
    assert_select "tbody td.text-red-600", text: "-2,000円"
    assert_select "p.text-red-600", text: "-2,000円"
  end

  test "should redirect daily detail when not logged in" do
    get calendar_daily_profit_loss_path(date: "2026-12-03")

    assert_redirected_to login_path
  end

  test "should redirect daily detail for invalid dates" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    [ "invalid", "2026-02-30" ].each do |date|
      get calendar_daily_profit_loss_path(date: date)

      assert_redirected_to calendar_path
      assert_equal "日付の形式が正しくありません", flash[:alert]
    end
  end

    test "should get position holding periods as json" do
    travel_to Time.zone.local(2026, 12, 27) do
      post login_path, params: {
        email: users(:one).email,
        password: "password123"
      }

      get calendar_position_holding_periods_path, params: {
        start: "2026-12-01",
        end: "2027-01-01"
      }, as: :json

      assert_response :success
      assert_equal "application/json", response.media_type
      assert_equal 2, response.parsed_body.size

      assert_equal({
        "id" => positions(:one).id,
        "symbol" => "XAUUSD",
        "asset_type" => "commodity",
        "side" => "long",
        "start_date" => "2026-12-01",
        "end_date" => "2026-12-27",
        "closed" => false,
        "total_profit_loss" => "3000.0",
        "settlements" => [
          {
            "id" => settlements(:one).id,
            "settlement_date" => "2026-12-03",
            "profit_loss" => "5000.0"
          },
          {
            "id" => settlements(:two).id,
            "settlement_date" => "2026-12-05",
            "profit_loss" => "-2000.0"
          }
        ]
      }, response.parsed_body.first)

      assert_empty response.parsed_body.last["settlements"]

      settlement_ids = response.parsed_body.flat_map do |period|
        period["settlements"].map { |settlement| settlement["id"] }
      end

      assert_not_includes settlement_ids, settlements(:three).id

      assert_includes response.headers["Cache-Control"], "no-store"
    end
  end

  test "should return last settlement date for closed position" do
    positions(:one).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_position_holding_periods_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_response :success

    period = response.parsed_body.find do |item|
      item["id"] == positions(:one).id
    end

    assert_equal true, period["closed"]
    assert_equal "2026-12-10", period["end_date"]
  end

  test "should exclude other users position holding periods" do
    travel_to Time.zone.local(2026, 12, 27) do
      post login_path, params: {
        email: users(:one).email,
        password: "password123"
      }

      get calendar_position_holding_periods_path, params: {
        start: "2026-12-01",
        end: "2027-01-01",
        user_id: users(:two).id
      }, as: :json

      assert_response :success

      ids = response.parsed_body.map { |period| period["id"] }

      assert_equal [ positions(:one).id, positions(:three).id ], ids
      assert_not_includes ids, positions(:two).id
    end
  end

  test "should redirect position holding periods request when not logged in" do
    get calendar_position_holding_periods_path, params: {
      start: "2026-12-01",
      end: "2027-01-01"
    }, as: :json

    assert_redirected_to login_path
  end

  test "should return empty array when no positions overlap the period" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_position_holding_periods_path, params: {
      start: "2026-11-01",
      end: "2026-12-01"
    }, as: :json

    assert_response :success
    assert_empty response.parsed_body
  end

  test "should reject invalid position holding period dates" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    [ nil, "invalid", "2026-02-30", [ "2026-12-01" ] ].each do |date|
      get calendar_position_holding_periods_path, params: {
        start: date,
        end: "2027-01-01"
      }, as: :json

      assert_response :bad_request
      assert_equal "日付の形式が正しくありません",
                   response.parsed_body["error"]
    end
  end

  test "should reject invalid position holding period ranges" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    [ "2026-12-01", "2026-11-30", "2027-02-02" ].each do |date|
      get calendar_position_holding_periods_path, params: {
        start: "2026-12-01",
        end: date
      }, as: :json

      assert_response :bad_request
      assert_equal "取得期間が正しくありません",
                   response.parsed_body["error"]
    end
  end

  test "should accept position holding period range of 62 days" do
    post login_path, params: {
      email: users(:one).email,
      password: "password123"
    }

    get calendar_position_holding_periods_path, params: {
      start: "2026-12-01",
      end: "2027-02-01"
    }, as: :json

    assert_response :success
  end
end
