require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @user = User.new(
      name: "テストユーザー",
      email: "newuser@example.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  test "正しい情報でユーザーを登録できる" do
    assert_difference "User.count", 1 do
      assert @user.save
    end
  end

  test "ユーザー名が空欄の場合は登録できない" do
    @user.name = ""

    assert_not @user.save
    assert @user.errors.of_kind?(:name, :blank)
  end

  test "ユーザー名が空白のみの場合は登録できない" do
    @user.name = "   "

    assert_not @user.save
    assert @user.errors.of_kind?(:name, :blank)
  end

  test "ユーザー名が49文字の場合は登録できる" do
    @user.name = "あ" * 49

    assert @user.save
  end

  test "ユーザー名が50文字の場合は登録できる" do
    @user.name = "あ" * 50

    assert @user.save
  end

  test "ユーザー名が51文字の場合は登録できない" do
    @user.name = "あ" * 51

    assert_not @user.save
    assert @user.errors.of_kind?(:name, :too_long)
  end

  test "メールアドレスが空欄の場合は登録できない" do
    @user.email = ""

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :blank)
  end

  test "メールアドレスが空白のみの場合は登録できない" do
    @user.email = "   "

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :blank)
  end

  test "メールアドレスが正しい形式の場合は登録できる" do
    @user.email = "test.user@example.com"

    assert @user.save
  end

  test "メールアドレスにアットマークがない場合は登録できない" do
    @user.email = "testexample.com"

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :invalid)
  end

  test "メールアドレスにドメインがない場合は登録できない" do
    @user.email = "test@"

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :invalid)
  end

  test "メールアドレスが254文字の場合は登録できる" do
    @user.email = "a" * 242 + "@example.com"

    assert @user.save
  end

  test "メールアドレスが255文字の場合は登録できる" do
    @user.email = "a" * 243 + "@example.com"

    assert @user.save
  end

  test "メールアドレスが256文字の場合は登録できない" do
    @user.email = "a" * 244 + "@example.com"

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :too_long)
  end

  test "登録済みのメールアドレスでは登録できない" do
    @user.email = users(:one).email

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :taken)
  end

  test "登録済みのメールアドレスを大文字にしても登録できない" do
    @user.email = users(:one).email.upcase

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :taken)
  end

  test "登録済みのメールアドレスの前後に空白があっても登録できない" do
    @user.email = "  #{users(:one).email}  "

    assert_not @user.save
    assert @user.errors.of_kind?(:email, :taken)
  end

  test "メールアドレスは小文字に変換して保存される" do
    @user.email = "NEWUSER@EXAMPLE.COM"

    assert @user.save
    assert_equal "newuser@example.com", @user.reload.email
  end

  test "メールアドレスの前後の空白は除去して保存される" do
    @user.email = "  newuser@example.com  "

    assert @user.save
    assert_equal "newuser@example.com", @user.reload.email
  end

  test "パスワードが空欄の場合は登録できない" do
    user = User.new(
      name: "テストユーザー",
      email: "newuser@example.com",
      password: "",
      password_confirmation: ""
    )

    assert_not user.save
    assert user.errors.of_kind?(:password, :blank)
  end

  test "パスワードが7文字の場合は登録できない" do
    @user.password = "pass123"
    @user.password_confirmation = "pass123"

    assert_not @user.save
    assert @user.errors.of_kind?(:password, :too_short)
  end

  test "パスワードが8文字の場合は登録できる" do
    @user.password = "pass1234"
    @user.password_confirmation = "pass1234"

    assert @user.save
  end

  test "パスワードが9文字の場合は登録できる" do
    @user.password = "pass12345"
    @user.password_confirmation = "pass12345"

    assert @user.save
  end

  test "確認用パスワードが空欄の場合は登録できない" do
    @user.password_confirmation = ""

    assert_not @user.save
    assert @user.errors.of_kind?(:password_confirmation, :blank)
  end

  test "パスワードと確認用パスワードが一致しない場合は登録できない" do
    @user.password_confirmation = "different123"

    assert_not @user.save
    assert @user.errors.of_kind?(:password_confirmation, :confirmation)
  end

  test "パスワードを変更せずにユーザー名を更新できる" do
    user = users(:one)
    original_password_digest = user.password_digest

    assert user.update(name: "変更後のユーザー名")
    assert_equal "変更後のユーザー名", user.reload.name
    assert_equal original_password_digest, user.password_digest
  end

  test "正しいパスワードで認証できる" do
    user = users(:one)

    assert_equal user, user.authenticate("password123")
  end

  test "誤ったパスワードでは認証できない" do
    user = users(:one)

    assert_equal false, user.authenticate("wrongpassword")
  end

  test "空欄のパスワードでは認証できない" do
    user = users(:one)

    assert_equal false, user.authenticate("")
  end

  test "パスワードはハッシュ化されて保存される" do
    assert @user.save

    user = @user.reload

    assert_not_equal "password123", user.password_digest
    assert BCrypt::Password.new(user.password_digest).is_password?("password123")
  end

  test "ユーザーは複数のポジションを持つことができる" do
    user = users(:one)

    assert_equal 2, user.positions.count
    assert_includes user.positions, positions(:one)
    assert_includes user.positions, positions(:three)
  end

  test "他のユーザーのポジションは含まれない" do
    user = users(:one)

    assert_not_includes user.positions, positions(:two)
  end

  test "ポジションを持たないユーザーのポジションは空である" do
    @user.save!

    assert_empty @user.positions
  end

  test "ユーザーは自分の決済データを取得できる" do
    user = users(:one)

    assert_equal 2, user.settlements.count
    assert_includes user.settlements, settlements(:one)
    assert_includes user.settlements, settlements(:two)
  end

  test "他のユーザーの決済データは含まれない" do
    user = users(:one)

    assert_not_includes user.settlements, settlements(:three)
  end

  test "複数のポジションに紐づく決済データを取得できる" do
    user = users(:one)

    settlement = positions(:three).settlements.create!(
      settlement_date: Date.new(2026, 12, 10),
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: 3000
    )

    assert_equal 3, user.settlements.count
    assert_includes user.settlements, settlements(:one)
    assert_includes user.settlements, settlements(:two)
    assert_includes user.settlements, settlement
  end

  test "決済データを持たないユーザーの決済データは空である" do
    @user.save!

    assert_empty @user.settlements
  end

  test "決済日ごとに損益を集計できる" do
    user = users(:one)

    result = user.daily_profit_losses(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1)
    )

    assert_equal({
      Date.new(2026, 12, 3) => BigDecimal("5000"),
      Date.new(2026, 12, 5) => BigDecimal("-2000")
    }, result)

    assert_equal [
      Date.new(2026, 12, 3),
      Date.new(2026, 12, 5)
    ], result.keys
  end

  test "同じ日の複数の決済損益を合算できる" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: Date.new(2026, 12, 3),
      settlement_price: 2680,
      quantity: 0.01,
      profit_loss: 3000
    )

    result = user.daily_profit_losses(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1)
    )

    assert_equal BigDecimal("8000"), result[Date.new(2026, 12, 3)]
    assert_equal 2, result.size
  end

  test "異なる投資対象の決済損益を合算できる" do
    user = users(:one)
    date = Date.new(2026, 12, 10)

    positions(:one).settlements.create!(
      settlement_date: date,
      settlement_price: 2700,
      quantity: 0.01,
      profit_loss: 4000
    )

    positions(:three).settlements.create!(
      settlement_date: date,
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: 3000
    )

    result = user.daily_profit_losses(
      start_date: date,
      end_date: date.next_day
    )

    assert_equal({ date => BigDecimal("7000") }, result)
  end

  test "他のユーザーの決済損益は集計に含まれない" do
    user = users(:one)
    date = Date.new(2026, 12, 5)

    positions(:two).settlements.create!(
      settlement_date: date,
      settlement_price: 149,
      quantity: 0.1,
      profit_loss: 10000
    )

    result = user.daily_profit_losses(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1)
    )

    assert_equal BigDecimal("-2000"), result[date]
    assert_not result.key?(Date.new(2026, 12, 8))
    assert_equal 2, result.size
  end

  test "開始日を含み終了日を含まない期間の損益を集計できる" do
    user = users(:one)

    result = user.daily_profit_losses(
      start_date: Date.new(2026, 12, 3),
      end_date: Date.new(2026, 12, 5)
    )

    assert_equal({
      Date.new(2026, 12, 3) => BigDecimal("5000")
    }, result)
  end

  test "決済が存在しない期間の日別損益は空である" do
    user = users(:one)

    result = user.daily_profit_losses(
      start_date: Date.new(2026, 11, 1),
      end_date: Date.new(2026, 12, 1)
    )

    assert_empty result
  end

  test "決済損益の合計がゼロの場合も取得できる" do
    user = users(:one)
    date = Date.new(2026, 12, 3)

    positions(:one).settlements.create!(
      settlement_date: date,
      settlement_price: 2600,
      quantity: 0.01,
      profit_loss: -5000
    )

    result = user.daily_profit_losses(
      start_date: date,
      end_date: date.next_day
    )

    assert_equal({ date => BigDecimal("0") }, result)
  end

  test "小数点を含む決済損益を正確に集計できる" do
    user = users(:one)
    date = Date.new(2026, 12, 10)

    positions(:one).settlements.create!(
      settlement_date: date,
      settlement_price: 2700,
      quantity: 0.01,
      profit_loss: BigDecimal("1000.25")
    )

    positions(:three).settlements.create!(
      settlement_date: date,
      settlement_price: 96000,
      quantity: 0.005,
      profit_loss: BigDecimal("-200.10")
    )

    result = user.daily_profit_losses(
      start_date: date,
      end_date: date.next_day
    )

    assert_equal({ date => BigDecimal("800.15") }, result)
    assert_instance_of BigDecimal, result[date]
  end

  test "自分のポジションの保有期間データのみ取得できる" do
    user = users(:one)
    today = Date.new(2026, 12, 27)

    result = user.position_holding_periods(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1),
      today: today
    )

    assert_equal 2, result.size
    assert_equal [ positions(:one).id, positions(:three).id ],
                 result.map { |period| period[:id] }

    assert_not_includes result.map { |period| period[:id] },
                        positions(:two).id

    assert_equal({
      id: positions(:one).id,
      symbol: positions(:one).symbol,
      asset_type: positions(:one).asset_type,
      side: positions(:one).side,
      start_date: positions(:one).entry_date,
      end_date: today,
      closed: false,
      total_profit_loss: BigDecimal("3000"),
      settlements: [
        {
          id: settlements(:one).id,
          settlement_date: settlements(:one).settlement_date,
          profit_loss: BigDecimal("5000")
        },
        {
          id: settlements(:two).id,
          settlement_date: settlements(:two).settlement_date,
          profit_loss: BigDecimal("-2000")
        }
      ]
    }, result.first)

    assert_empty result.last[:settlements]
  end

  test "全決済済みポジションの保有終了日を取得できる" do
    position = positions(:one)

    position.settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    result = users(:one).position_holding_periods(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1),
      today: Date.new(2026, 12, 27)
    )

    period = result.find { |item| item[:id] == position.id }

    assert period[:closed]
    assert_equal Date.new(2026, 12, 10), period[:end_date]
  end

  test "表示期間より前に開始した保有中ポジションも取得できる" do
    result = users(:one).position_holding_periods(
      start_date: Date.new(2026, 12, 15),
      end_date: Date.new(2027, 1, 1),
      today: Date.new(2026, 12, 27)
    )

    assert_equal 2, result.size
    assert_equal Date.new(2026, 12, 1),
                 result.first[:start_date]
  end

  test "表示期間より前に全決済されたポジションは取得しない" do
    positions(:one).settlements.create!(
      settlement_date: "2026-12-10",
      settlement_price: 2700,
      quantity: "0.05",
      profit_loss: 5000
    )

    result = users(:one).position_holding_periods(
      start_date: Date.new(2026, 12, 11),
      end_date: Date.new(2027, 1, 1),
      today: Date.new(2026, 12, 27)
    )

    assert_equal [ positions(:three).id ],
                 result.map { |period| period[:id] }
  end

  test "表示期間の終了日以降に開始するポジションは取得しない" do
    result = users(:one).position_holding_periods(
      start_date: Date.new(2026, 11, 1),
      end_date: Date.new(2026, 12, 1),
      today: Date.new(2026, 12, 27)
    )

    assert_empty result
  end

  test "ポジションが存在しない場合は空の配列を返す" do
    @user.save!

    result = @user.position_holding_periods(
      start_date: Date.new(2026, 12, 1),
      end_date: Date.new(2027, 1, 1),
      today: Date.new(2026, 12, 27)
    )

    assert_empty result
  end

  test "表示期間内の決済のみ取得し同日の複数決済も保持する" do
    position = positions(:one)

    same_day_settlement = position.settlements.create!(
      settlement_date: "2026-12-05",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 0
    )

    position.settlements.create!(
      settlement_date: "2026-12-06",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 1000
    )

    result = users(:one).position_holding_periods(
      start_date: Date.new(2026, 12, 5),
      end_date: Date.new(2026, 12, 6),
      today: Date.new(2026, 12, 27)
    )

    period = result.find { |item| item[:id] == position.id }
    markers = period[:settlements]

    assert_equal BigDecimal("4000"), period[:total_profit_loss]
    assert_equal 2, markers.size

    assert_equal [ settlements(:two).id, same_day_settlement.id ].sort,
                 markers.map { |marker| marker[:id] }

    assert markers.all? { |marker| marker[:settlement_date] == Date.new(2026, 12, 5) }

    assert_includes markers.map { |marker| marker[:profit_loss] }, BigDecimal("-2000")
    assert_includes markers.map { |marker| marker[:profit_loss] }, BigDecimal("0")
  end

  test "保有期間別に決済損益を集計できる" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-15",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 8000
    )

    assert_equal({
      short: BigDecimal("5000"),
      medium: BigDecimal("-2000"),
      long: BigDecimal("8000")
    }, user.holding_period_profit_losses)
  end

  test "同じ保有期間の利益と損失を合算できる" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-03",
      settlement_price: 2600,
      quantity: "0.01",
      profit_loss: -1000
    )

    assert_equal({
      short: BigDecimal("4000"),
      medium: BigDecimal("-2000"),
      long: BigDecimal("0")
    }, user.holding_period_profit_losses)
  end

  test "異なるポジションの決済損益を保有期間別に合算できる" do
    user = users(:one)

    positions(:three).settlements.create!(
      settlement_date: "2026-12-09",
      settlement_price: 96000,
      quantity: "0.005",
      profit_loss: 3000
    )

    assert_equal BigDecimal("8000"),
                 user.holding_period_profit_losses[:short]
  end

  test "他のユーザーの決済損益は保有期間別集計に含まれない" do
    user = users(:one)

    positions(:two).settlements.create!(
      settlement_date: "2026-12-05",
      settlement_price: 150,
      quantity: "0.1",
      profit_loss: 10000
    )

    assert_equal({
      short: BigDecimal("5000"),
      medium: BigDecimal("-2000"),
      long: BigDecimal("0")
    }, user.holding_period_profit_losses)
  end

  test "決済データが存在しない場合はすべて0を返す" do
    @user.save!

    assert_equal({
      short: BigDecimal("0"),
      medium: BigDecimal("0"),
      long: BigDecimal("0")
    }, @user.holding_period_profit_losses)
  end

  test "小数点を含む決済損益を保有期間別に正確に集計できる" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-03",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: BigDecimal("1000.25")
    )

    result = user.holding_period_profit_losses

    assert_equal BigDecimal("6000.25"), result[:short]
    assert_instance_of BigDecimal, result[:short]
  end

  test "保有期間別の決済損益が相殺される場合は0を返す" do
    user = users(:one)

    positions(:one).settlements.create!(
      settlement_date: "2026-12-03",
      settlement_price: 2600,
      quantity: "0.01",
      profit_loss: -5000
    )

    assert_equal BigDecimal("0"),
                 user.holding_period_profit_losses[:short]
  end

  test "決済の登録編集削除後に最新の保有期間別損益を取得できる" do
    user = users(:one)
    position = positions(:one)

    settlement = position.settlements.create!(
      settlement_date: "2026-12-15",
      settlement_price: 2700,
      quantity: "0.01",
      profit_loss: 3000
    )

    assert_equal BigDecimal("3000"),
                 user.holding_period_profit_losses[:long]

    settlement.update!(
      settlement_date: "2026-12-03",
      profit_loss: 4000
    )

    result = user.holding_period_profit_losses

    assert_equal BigDecimal("9000"), result[:short]
    assert_equal BigDecimal("0"), result[:long]

    settlement.destroy!

    assert_equal({
      short: BigDecimal("5000"),
      medium: BigDecimal("-2000"),
      long: BigDecimal("0")
    }, user.holding_period_profit_losses)
  end
end
