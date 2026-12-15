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
end
