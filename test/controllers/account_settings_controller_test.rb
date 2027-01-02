require "test_helper"

class AccountSettingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @other_user = users(:two)
  end

  test "ログインユーザーはアカウント設定画面を表示できる" do
    login_as(@user)

    get account_settings_path

    assert_response :success
    assert_select "h1", text: "アカウント設定"
  end

  test "自身のユーザー名とメールアドレスが表示される" do
    login_as(@user)

    get account_settings_path

    assert_response :success
    assert_select "p", text: @user.name
    assert_select "p", text: @user.email
  end

  test "他のユーザーのアカウント情報は表示されない" do
    login_as(@user)

    get account_settings_path, params: { id: @other_user.id }

    assert_response :success
    assert_select "p", text: @user.email
    assert_select "p", text: @other_user.name, count: 0
    assert_not_includes response.body, @other_user.email
  end

  test "パスワードとパスワードハッシュは表示されない" do
    login_as(@user)

    get account_settings_path

    assert_response :success
    assert_select "p", text: "非表示"
    assert_not_includes response.body, "password123"
    assert_not_includes response.body, @user.password_digest
  end

  test "未ログインユーザーはアクセスできない" do
    get account_settings_path

    assert_redirected_to login_path
    assert_not_includes response.body, @user.email
  end

  test "ヘッダーからアカウント設定画面へ遷移できる" do
    login_as(@user)

    get calendar_path

    assert_response :success
    assert_select "a[href=?]", account_settings_path, text: @user.name
  end

  test "カレンダーへ戻るリンクが表示される" do
    login_as(@user)

    get account_settings_path

    assert_select "a[href=?]", calendar_path, text: "カレンダーへ戻る"
  end

  test "アカウント設定画面はキャッシュされない" do
    login_as(@user)

    get account_settings_path

    assert_response :success
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  test "ユーザー名変更画面へのリンクが表示される" do
    login_as(@user)

    get account_settings_path

    assert_response :success
    assert_select "a[href=?]", edit_user_name_path,
                  text: "変更する"
  end

  private

  def login_as(user)
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end
end
