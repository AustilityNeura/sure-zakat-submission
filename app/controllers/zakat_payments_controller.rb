class ZakatPaymentsController < ApplicationController
  before_action :no_store
  before_action :require_preview_features!
  before_action :require_non_guest!

  def create
    review = ZakatReview.where(user: Current.user).find(params[:zakat_review_id])
    payment = ZakatPayment.record(review, Current.user, params.expect(zakat_payment: %i[amount paid_on request_id]).to_h)
    saved = payment.persisted?

    if turbo_frame_request?
      payments = ZakatPayment.for_assessment(review).order(paid_on: :desc, created_at: :desc).to_a
      status = ZakatReview::PaymentStatus.new(review, paid: payments.sum(&:amount))
      render partial: "zakat_reviews/payments", formats: [ :html ], status: saved ? :ok : :unprocessable_entity,
        locals: { review: review, payments: payments, payment_status: status,
                  payment: saved ? ZakatPayment.form_for(status) : payment, expanded: true, recorded: saved }
    else
      flash[saved ? :notice : :alert] = saved ? t("zakat.payments.recorded") : payment.errors.full_messages.to_sentence
      redirect_to zakat_review_path(review, locale: locale_from_param, record_payment: "1", anchor: "zakat-payment-panel"),
        status: :see_other
    end
  end
end
