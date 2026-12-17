class ZakatReview::Dashboard
  Portion = Struct.new(:account, :name, :amount, :currency, :value, :status, :start_on, :matures_on,
    :progress, :acquired_on, :provenance, :transferred, :in_transit, :reference, :review_step,
    :balance_on, :original_amount, :original_currency, keyword_init: true)

  # These issues make the reconstructed cash timeline unreliable even for
  # individually dated receipts.
  CASH_TIMELINE_ISSUES = %i[balance sync brokerage_availability hawl_balance hawl_ledger_currency
    hawl_ownership hawl_transfer hawl_fifo hawl_income hawl_exchange].freeze

  attr_reader :currency, :date, :nisab, :report, :portions, :prior

  def initialize(viewer:, currency:, date: Date.current)
    @currency, @date = currency, date
    accounts = viewer.accessible_accounts.historical.alphabetically.to_a
    @accessible_ids = accounts.map(&:id).to_set
    @prior = ZakatReview.where(user: viewer, currency: currency, method_version: ZakatReview::METHOD,
      assessment_date: ..date).order(created_at: :desc).first
    @prior = nil if prior && !accessible?(prior)
    market = ZakatReview::MetalQuote::INTERNATIONAL
    quote = Rails.cache.fetch([ "zakat", "dashboard_quote", currency, date ], expires_in: 3.minutes) do
      ZakatReview::MetalQuote.international(currency: currency, date: date)
    end
    @nisab = ZakatReview::MetalQuote.gold_nisab(quote) if quote
    if prior && quote
      answers = prior.answers.except("quote_issue", "metal_quote", "gold_price", "silver_price")
      answers = ZakatReview::MetalQuote.apply(answers, quote: quote, market: market, currency: currency, date: date)
      # A previously confirmed anniversary needs confirmation again for a new date.
      answers = answers.except("calendar_confirmed") if date != prior.assessment_date
      review = ZakatReview.new(user: viewer, assessment_date: date, currency: currency,
        method_version: ZakatReview::METHOD, answers: answers)
      @report = ZakatReview::Report.new(review, viewer, preview: true)
    end
    @portions = tracked_portions + unreviewed_cash(accounts)
  end

  def accessible?(review)
    review.account_ids.all? { |id| @accessible_ids.include?(id) }
  end

  def estimate_state
    return :verified if report&.complete? && !prior.snapshot["draft"] && !extra_cash? &&
      !report.scoped? && date == prior.assessment_date && report.revision == prior.snapshot["revision"]
    return :provisional if !extra_cash? && report&.complete? && !report.scoped?
    return :partial if report&.verified_subtotal? || (report&.complete? && report.calculation.total.positive?)

    :unavailable
  end

  def estimate
    report.calculation.total unless estimate_state == :unavailable
  end

  def nisab_state
    return :unverified unless report&.calculation && report.hawl && timeline_reliable?
    return :unverified if report.hawl.nisab_status == :below && (extra_cash? || report.scoped? || !report.complete?)

    report.hawl.nisab_status
  end

  def nisab_progress
    return unless nisab&.positive? && report&.complete?
    return if nisab_state == :unverified

    pool = report.calculation.pool
    partial = report.scoped? || extra_cash?
    # Reviewed wealth can establish that Nisab was met. A shortfall needs
    # complete coverage because additional wealth could close the gap.
    return if partial && pool < nisab

    { percentage: (pool * 100 / nisab).floor, remaining: [ nisab - pool, 0 ].max, partial: partial }
  end

  def total(status = nil)
    valued = status ? portions.select { |portion| portion.status == status } : portions
    amounts = valued.filter_map(&:value)
    amounts.sum if amounts.any?
  end

  def upcoming
    portions.select { |portion| portion.status == :pending && portion.matures_on && portion.start_on && portion.matures_on > date }
      .min_by(&:matures_on)
  end

  def projected_due(portion)
    portion.value * ZakatReview::Calculation::RATE if portion.value && portion.status == :pending &&
      portion.start_on && estimate_state.in?(%i[verified provisional]) && nisab_state == :above &&
      portion.provenance.present?
  end

  def needs_review?
    portions.any? { |portion| portion.status == :review } || report&.issues&.any? ||
      (report&.scoped? || prior.present? && report.nil?)
  end

  private
    def extra_cash?
      portions.any? { |portion| portion.provenance == :unreviewed }
    end

    def timeline_reliable?
      report.issues.none? { |key, _| CASH_TIMELINE_ISSUES.include?(key) }
    end

    def tracked_portions
      return [] unless report

      cash = report.rows.flat_map do |row|
        data = report.hawl&.rows&.[](row[:id])
        next [] unless data

        reliable = timeline_reliable? && data[:rate]
        data[:lots].filter_map do |lot|
          next if lot.status == :excluded

          status = lot.status if reliable
          status = :awaiting if status.in?(%i[pending unknown]) && report.hawl.nisab_status == :below
          status = :review if status == :pending && lot.start_on.nil?
          status = :review unless status.in?(%i[mature pending awaiting])
          Portion.new(account: row[:name], name: lot.name, amount: lot.remaining, currency: row[:currency],
            value: (lot.remaining * data[:rate] if data[:rate]), status: status,
            start_on: status.in?(%i[mature pending]) ? lot.start_on : nil,
            matures_on: status.in?(%i[mature pending]) && lot.start_on ? lot.matures_on : nil,
            progress: status.in?(%i[mature pending]) ? lot.progress : nil,
            acquired_on: lot.acquired_on, provenance: lot.provenance, transferred: lot.transferred,
            in_transit: lot.in_transit, reference: lot.reference, review_step: row[:id],
            original_amount: lot.original_amount, original_currency: lot.original_currency)
        end
      end
      assets = report.rows.filter_map do |row|
        next unless row[:kind] == "trade" && row[:owned] && row[:rate]

        dated_portion(row, account: row[:name], amount: row[:owned] * row[:rate], status: row[:classification], review_step: row[:id])
      end
      metals = Array(report.metal_lots&.rows).filter_map do |row|
        next if row[:status] == :exempt

        dated_portion(row, name: row[:label].presence || row[:metal], amount: row[:value], status: row[:status])
      end
      cash + assets + metals
    end

    def dated_portion(row, amount:, status:, account: nil, name: nil, review_step: nil)
      status = :review unless status.in?(%i[mature pending]) && timeline_reliable?
      start_on, matures_on = row.values_at(:start_on, :matures_on) unless status == :review
      progress = ((date - start_on) * 100 / (matures_on - start_on)).floor.clamp(0, 100) if start_on && matures_on && matures_on > start_on
      Portion.new(account: account, name: name, amount: amount, currency: currency, value: amount,
        status: status, start_on: start_on, matures_on: matures_on, progress: progress,
        acquired_on: row[:acquired_on], review_step: review_step)
    end

    def unreviewed_cash(accounts)
      tracked = report&.hawl&.rows || {}
      depositories = accounts.select { |account| account.depository? && account.status == "active" && !tracked.key?(account.id) }
      rows = ZakatReview::DatedAssets.new(accounts: depositories, date: date).rows
      rates = ExchangeRate.where(from_currency: depositories.map(&:currency).uniq, to_currency: currency, date: date)
        .pluck(:from_currency, :rate).to_h
      rows.filter_map do |row|
        next if row.amount && !row.amount.positive?

        account = row.account
        rate = account.currency == currency ? 1 : rates[account.currency]
        Portion.new(account: account.name, amount: row.amount, currency: account.currency,
          value: (row.amount * rate if row.amount && rate&.positive?), status: :review,
          provenance: :unreviewed, review_step: account.id, balance_on: row.date)
      end
    end
end
