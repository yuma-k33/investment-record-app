require "test_helper"

class StaticPagesControllerTest < ActionDispatch::IntegrationTest
  test "should get top" do
    get root_url
    assert_response :success
    assert_select "h1", "Investment Record App"
  end

  test "should display header and footer" do
    get root_url
    assert_response :success
    assert_select "header", 1
    assert_select "header a", "Investment Record App"
    assert_select "footer", 1
    assert_select "footer nav", 1
  end

  test "should get terms without login" do
    get terms_url

    assert_response :success
    assert_select "h1", "利用規約"
    assert_select "a[href=?]", privacy_policy_path,
                  text: "プライバシーポリシー"
  end

  test "should get privacy policy without login" do
    get privacy_policy_url

    assert_response :success
    assert_select "h1", "プライバシーポリシー"
    assert_select "h2", "第1条（取得する情報）"
    assert_select "h2", "第2条（情報の利用目的）"
    assert_select "h2", "第3条（個人情報の安全管理）"
  end

  test "should display legal page links in footer" do
    get root_url

    assert_response :success
    assert_select "footer nav" do
      assert_select "a[href=?]", terms_path,
                    text: "利用規約", count: 1
      assert_select "a[href=?]", privacy_policy_path,
                    text: "プライバシーポリシー", count: 1
    end
  end

  test "should display investment disclaimer in terms" do
    get terms_url

    assert_response :success
    assert_select "h2", "第10条（免責事項）"
    assert_select "li", /投資助言を提供するものでもありません/
    assert_select "li", /投資に関する最終的な判断は、ユーザー自身の責任/
  end

  test "should display contact email on legal pages" do
    email = "investmentrecordapp.support@gmail.com"

    [ terms_url, privacy_policy_url ].each do |url|
      get url

      assert_response :success
      assert_select "a[href=?]", "mailto:#{email}",
                    text: email, count: 1
    end
  end

  test "TOPページにサービス概要と主な機能が表示される" do
    get root_path

    assert_response :success
    assert_select "title", "Investment Record App"
    assert_select "h2", "主な機能"
    assert_select "h3", "取引記録"
    assert_select "h3", "カレンダー"
    assert_select "h3", "保有期間別の損益集計"
  end

  test "未ログインユーザーには新規登録とログインへのリンクが表示される" do
    get root_path

    assert_response :success

    assert_select "main" do
      assert_select "a[href=?]", new_user_path,
                    text: "無料で始める", count: 2
      assert_select "a[href=?]", login_path,
                    text: "ログイン", count: 1
    end
  end

  test "ログインユーザーにはカレンダーと損益集計へのリンクが表示される" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_redirected_to calendar_path

    get root_path

    assert_response :success

    assert_select "main" do
      assert_select "a[href=?]", calendar_path,
                    text: "カレンダーを開く", count: 2
      assert_select "a[href=?]", holding_period_profit_losses_path,
                    text: "損益集計を見る", count: 1
      assert_select "a[href=?]", new_user_path, count: 0
      assert_select "a[href=?]", login_path, count: 0
    end
  end
end
