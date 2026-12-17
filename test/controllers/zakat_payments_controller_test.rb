require "test_helper"

class ZakatPaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:family_admin)
    @user.update!(preferences: @user.preferences.to_h.merge("preview_features_enabled" => true))
    @user.family.update!(currency: "USD")
    sign_in @user
    ZakatReview::MetalQuote.stubs(:international).returns(nil)
    @review = saved_review
  end

  test "records partial payments once and clears the remaining balance for the assessment date" do
    token = SecureRandom.uuid
    assert_difference("ZakatPayment.count", 1) { record_payment(@review, "75.50", token: token) }
    assert_response :success
    assert_select "#zakat-payment-panel", text: /Partially paid/
    assert_select "#zakat-payment-panel dd", text: "149.5 USD"
    assert_no_difference("ZakatPayment.count") { record_payment(@review, "75.50", token: token) }
    assert_response :success

    updated_estimate = saved_review
    assert_difference("ZakatPayment.count", 1) { record_payment(updated_estimate, "149.50") }
    assert_response :success
    assert_select "#zakat-payment-panel", text: /Zakat payment recorded/
    assert_select "#zakat-payment-panel dd", text: "0 USD"
    assert_equal "225", @review.reload.snapshot.fetch("total")
    assert_equal Date.current.yesterday, ZakatPayment.for_assessment(@review).first.paid_on

    different_day = saved_review(date: Date.current.yesterday)
    @user.update!(locale: "ar")
    get zakat_reviews_path
    assert_response :success
    assert_select "tr:has(a[href*=?])", zakat_review_path(updated_estimate) do
      assert_select "td", text: I18n.t("zakat.payments.states.paid", locale: :ar)
    end
    assert_select "tr:has(a[href*=?])", zakat_review_path(different_day) do
      assert_select "td", text: I18n.t("zakat.payments.states.unpaid", locale: :ar)
    end
    assert_select "main dt", text: I18n.t("zakat.payments.dashboard_remaining", locale: :ar)
  end

  test "rejects excess amounts, future payment dates and incomplete estimates" do
    draft = saved_review(snapshot: { "draft" => true, "total" => nil })

    assert_no_difference("ZakatPayment.count") do
      record_payment(@review, "225.01")
      assert_response :unprocessable_entity
      record_payment(@review, "10", paid_on: Date.tomorrow)
      assert_response :unprocessable_entity
      record_payment(draft, "10")
      assert_response :unprocessable_entity
    end
  end

  test "checks ownership and current account access before accepting payments" do
    other_review = saved_review(user: users(:family_member))
    account = @user.accessible_accounts.historical.first!
    @review.update!(answers: { "accounts" => { account.id => { "kind" => "cash" } } })

    assert_no_difference("ZakatPayment.count") do
      record_payment(other_review, "25")
      assert_response :not_found
      User.any_instance.stubs(:accessible_accounts).returns(Account.none)
      record_payment(@review, "25")
      assert_response :not_found
    end
  end

  private
    def saved_review(user: @user, date: Date.current, snapshot: { "total" => "225", "balances" => {} })
      ZakatReview.create!(user: user, assessment_date: date, currency: "USD", method_version: ZakatReview::METHOD,
        answers: {}, snapshot: snapshot)
    end

    def record_payment(review, amount, token: SecureRandom.uuid, paid_on: Date.current.yesterday)
      post zakat_review_payments_path(review, locale: :en), params: {
        zakat_payment: { amount: amount, paid_on: paid_on.iso8601, request_id: token }
      }, headers: { "Turbo-Frame" => "zakat-payment-panel", "Accept" => "text/vnd.turbo-stream.html, text/html" }
    end
end
