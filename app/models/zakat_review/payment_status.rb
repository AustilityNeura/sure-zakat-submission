class ZakatReview::PaymentStatus
  attr_reader :total, :paid, :remaining

  def self.for_reviews(reviews, viewer)
    return {} if reviews.empty?

    totals = ZakatPayment.where(user: viewer, assessment_date: reviews.map(&:assessment_date).uniq, currency: reviews.map(&:currency).uniq)
      .group(:assessment_date, :currency).sum(:amount)
    reviews.to_h { |review| [ review.id, new(review, paid: totals.fetch([ review.assessment_date, review.currency ], 0)) ] }
  end

  def initialize(review, paid:)
    saved_total = review.snapshot["total"] unless review.snapshot["draft"]
    @total = Money.new(saved_total.to_d, review.currency).for_display.amount if saved_total
    @paid = paid
    @remaining = [ total - paid, 0 ].max if total
  end

  def state
    return :draft unless total
    return :none_due if total.zero?
    return :paid if remaining.zero?
    return :partial if paid.positive?

    :unpaid
  end

  def recordable?
    remaining&.positive?
  end
end
