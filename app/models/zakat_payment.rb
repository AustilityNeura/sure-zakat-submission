class ZakatPayment < ApplicationRecord
  belongs_to :user

  validates :assessment_date, :currency, :paid_on, :request_id, presence: true
  validates :assessment, presence: true, on: :create
  validates :amount, numericality: { greater_than: 0 }
  validate :validate_payment_details
  validate :validate_amount_against_assessment, if: :assessment

  attr_accessor :assessment

  def self.for_assessment(review)
    where(user_id: review.user_id, assessment_date: review.assessment_date, currency: review.currency)
  end

  def self.form_for(status)
    new(amount: status.remaining, paid_on: Date.current, request_id: SecureRandom.uuid)
  end

  def self.record(review, viewer, attributes)
    viewer.with_lock do
      review.authorized_accounts(viewer)
      existing = for_assessment(review).find_by(request_id: attributes[:request_id]) if attributes[:request_id].present?
      next existing if existing

      new(attributes.merge(user: viewer, assessment: review, assessment_date: review.assessment_date,
        currency: review.currency)).tap(&:save)
    end
  end

  private
    def validate_payment_details
      if !paid_on_before_type_cast.is_a?(Date) && !paid_on_before_type_cast.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
        errors.add(:paid_on, :invalid)
      elsif paid_on&.future?
        errors.add(:paid_on, :future)
      end

      if amount && (!amount.finite? || (currency.present? && amount.round(Money::Currency.new(currency).default_precision) != amount))
        errors.add(:amount, :precision)
      end
      errors.add(:request_id, :taken) if request_id && self.class.where(user_id: user_id, request_id: request_id).where.not(id: id).exists?
    end

    def validate_amount_against_assessment
      return unless amount&.finite?

      status = ZakatReview::PaymentStatus.new(assessment, paid: self.class.for_assessment(assessment).sum(:amount))
      errors.add(:amount, :exceeds_remaining) if !status.recordable? || amount > status.remaining
    end
end
