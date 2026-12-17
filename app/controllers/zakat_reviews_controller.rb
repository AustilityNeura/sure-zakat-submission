class ZakatReviewsController < ApplicationController
  before_action :no_store
  before_action :require_preview_features!
  before_action :require_non_guest!, only: :create
  before_action :load_review, only: %i[show]
  before_action :load_accounts, only: %i[new create asset_choices]
  helper_method :dated_assets
  helper_method :smart_review

  def index
    @dashboard = ZakatReview::Dashboard.new(viewer: Current.user, currency: Current.family.currency)
    @reviews = ZakatReview.where(user: Current.user).order(created_at: :desc).limit(50)
      .select { |review| @dashboard.accessible?(review) }
    @payment_statuses = ZakatReview::PaymentStatus.for_reviews(@reviews, Current.user)
    today_review = @reviews.find do |review|
      review.assessment_date == @dashboard.date && review.currency == @dashboard.currency && review.snapshot["total"].present?
    end
    @today_payment = @payment_statuses[today_review&.id]
  end

  def new
    @smart_mode = params[:flow] == "smart" && turbo_frame_request_id == "zakat-wizard"
    if @smart_mode
      prepare_workspace
      return render(partial: "zakat_reviews/smart_dialog") unless performed?
      return
    end
    return prepare_workspace unless params[:flow] == "wizard"

    @date = Date.current
    @answers = {}
    @market = params[:market].to_s.presence || ZakatReview::MetalQuote::INTERNATIONAL
    owner_reviews = ZakatReview.where(user: Current.user)
    dashboard_source = owner_reviews.find_by(id: params[:dashboard_from], currency: Current.family.currency,
      method_version: ZakatReview::METHOD) if params[:dashboard_from].present?
    prior = if params[:from].present?
      owner_reviews.find(params[:from]).tap { |review| review.authorized_accounts(Current.user) }
    elsif dashboard_source
      dashboard_source.tap { |review| review.authorized_accounts(Current.user) }
    else
      owner_reviews.where(method_version: [ ZakatReview::METHOD, ZakatReview::LOCAL_PRICE_METHOD, ZakatReview::COVERAGE_METHOD ]).order(created_at: :desc).first
    end
    reuse_evidence(prior, same_date: params[:from].present?, historical: dashboard_source.present?) if prior
    if params[:review_account].present? && (account = dated_assets.find { |row| row.account.id == params[:review_account] }&.account)
      @answers["accounts"] ||= {}
      @answers["accounts"][account.id] ||= { "kind" => "cash" } if account.depository?
      @initial_step = "account-#{account.id}" if @answers["accounts"].key?(account.id)
    elsif prior && params[:review_history] == "1"
      @initial_step = "evidence"
    end
  end

  def metal_quotes
    @date = Date.iso8601(params[:date].presence&.to_s || Date.current.iso8601)
    @market = params[:market].to_s.presence || ZakatReview::MetalQuote::INTERNATIONAL
    currency = Current.family.currency
    if international_market?
      @quote = ZakatReview::MetalQuote.international(currency: currency, date: @date)
      return render layout: false
    end

    @local = ZakatReview::MetalQuote.current(market: @market, date: @date, currency: currency)
    @quote = @local.quote
    if @date == Date.current && ZakatReview::MetalQuote.valid_market?(@market) && @quote&.dig("records", "gold").nil?
      @indicative = ZakatReview::MetalQuote.benchmark(currency: "USD")
    end
    render layout: false
  rescue Date::Error
    head :bad_request
  end

  def asset_choices
    @date = Date.iso8601(params[:date].to_s)
    return head :bad_request if @date.future?

    render partial: "zakat_reviews/asset_choices", locals: { selections: {} }
  rescue Date::Error
    head :bad_request
  end

  def create
    @workspace_mode = params[:workspace] == "1"
    @smart_mode = @workspace_mode && params[:smart] == "1"
    @date = Date.iso8601(params.require(:assessment_date).to_s)
    raise Date::Error if @date.future?

    fields = params.require(:review)
    raise ActionController::ParameterMissing, :review unless fields.is_a?(ActionController::Parameters)
    @answers = fields.permit(:market, :gold_price, :quote_source, :silver_price, :quote_market, :quote_date, :quote_currency,
      :quote_unit, :gold_purity, :silver_purity, :quote_confirmed, :quote_normalized, :historical_market, :historical_currency,
      :historical_local_confirmed, :confirmed, :historical_prices, :historical_assets,
      :historical_ceiling, :historical_start, :historical_end, :historical_source, :fifo_confirmed, :calendar_confirmed,
      :cash_pool_complete, metal_lots: ZakatReview::MetalLots::FIELDS).to_h
    if @answers["metal_lots"].is_a?(Hash)
      @answers["metal_lots"] = @answers["metal_lots"].values
    end
    if @smart_mode
      Array(@answers["metal_lots"]).each do |lot|
        lot["share"] = "0" if lot["metal"].present? && lot["share"].blank?
      end
    end
    selections = params[:accounts] || ActionController::Parameters.new
    raise ActionController::ParameterMissing, :accounts unless selections.is_a?(ActionController::Parameters)
    @answers["accounts"] = selections.each_pair.filter_map do |id, fields|
      next unless fields.is_a?(ActionController::Parameters) && (@workspace_mode || fields[:kind].present?)
      input = fields.permit(:kind, :share, :opening_lots, :acquisition_dates, :spending_sources, :income_treatments,
        :ownership_changed, :cash_available, :acquired_on, :acquisition_method, :value_confirmed, :trade_intent,
        :collectible, :capital_origin, :capital_on, :capital_evidence, :funding_entry, :sale_entry,
        :capital_confirmed, :holdings_treatment, :ownership_choice).to_h.compact_blank
      if @workspace_mode
        case input.delete("ownership_choice")
        when "sole" then input["share"] = "100"
        when "shared" then input.delete("share") if input["share"] == "100"
        when "none"
          input["kind"] = "excluded"
          input.delete("share")
        end
        input.delete_if { |key, value| value == "0" && workspace_account_flags.include?(key) }
      end
      [ id, input ]
    end.to_h

    currency = Current.family.currency
    if @workspace_mode
      load_workspace(input: @answers.fetch("accounts"))
      @answers["accounts"] = @workspace.selections
      @answers["workspace_accounts"] = @workspace.inputs
      normalize_workspace_answers
      include_registered_metals
    end
    @market = @answers["market"].presence || ZakatReview::MetalQuote::INTERNATIONAL
    @metal_quote_token = params.dig(:review, :metal_quote)
    @metal_quote = ZakatReview::MetalQuote.verify(@metal_quote_token, market: @market, currency: currency, date: @date)
    if international_market? && !@metal_quote
      @metal_quote = @workspace_mode ? workspace_quote(currency) : ZakatReview::MetalQuote.international(currency: currency, date: @date)
      @metal_quote_token = ZakatReview::MetalQuote.sign(@metal_quote) if @metal_quote
    end
    answers = ZakatReview::MetalQuote.apply(@answers, quote: @metal_quote, market: @market, currency: currency, date: @date)
    review = ZakatReview.new(user: Current.user, assessment_date: @date, currency: currency,
      method_version: (international_market? ? ZakatReview::METHOD : ZakatReview::LOCAL_PRICE_METHOD), answers: answers)
    remember = @workspace_mode && params[:remember_account].present?
    remember_market = @workspace_mode && params[:remember_market] == "1"
    preview = params[:preview] == "1" || remember || remember_market ||
      (@smart_mode && (params[:smart_step].present? || params[:defer_issue].present? || params[:smart_account].present?))
    save_evidence = params[:save_evidence] == "1"
    consistent_read do
      @report = ZakatReview::Report.new(review, Current.user, preview: preview || save_evidence)
      @workspace.report = @report if @workspace
      review.answers["historical_fx"] = @report.historical_fx if @report.historical_fx
      @needs_confirmation = !preview && !save_evidence && @report.revision.present? && @report.revision != params[:reviewed_revision]
      if save_evidence && (@workspace ? @workspace.saveable_evidence? : @report.evidence_saveable?)
        review.update!(snapshot: @report.snapshot.merge("draft" => true, "total" => nil))
      elsif (@workspace ? @workspace.complete? : @report.complete?) && !preview && !save_evidence && !@needs_confirmation
        review.update!(snapshot: @report.snapshot)
      end
    end
    if remember
      fact_date = params[:fact_dates]
      effective_on = Date.iso8601(fact_date[params[:remember_account]].to_s) if fact_date.is_a?(ActionController::Parameters)
      @remembered = @workspace.remember(params[:remember_account], effective_on)
    elsif remember_market
      @market_remembered = ZakatReview::AccountFacts.new(Current.user).save_market(@market)
    end
    if review.persisted?
      redirect_to zakat_review_path(review, locale: locale_from_param), status: :see_other
    elsif @smart_mode && request.format.turbo_stream?
      render turbo_stream: turbo_stream.replace("zakat-review-form", partial: "zakat_reviews/smart_workspace")
    elsif preview
      respond_to do |format|
        format.turbo_stream do
          partial = @workspace_mode ? "zakat_reviews/review_workspace" : "zakat_reviews/form"
          render turbo_stream: turbo_stream.replace("zakat-review-form", partial: partial)
        end
        format.html { render :new }
      end
    else
      render :new, formats: :html, status: :unprocessable_entity
    end
  rescue Date::Error, ActionController::ParameterMissing
    @answers ||= {}
    @date = Date.current if @date.nil? || @date.future?
    @market ||= @answers["market"].presence || ZakatReview::MetalQuote::INTERNATIONAL
    load_workspace(input: @answers["accounts"]) if @workspace_mode && !@workspace
    flash.now[:alert] = t("zakat.issues.date")
    render :new, formats: :html, status: :unprocessable_entity
  end

  def show
    @draft = @review.snapshot["draft"] == true
    @report = consistent_read { ZakatReview::Report.new(@review, Current.user, preview: @draft) }
    @changed = !@draft && (!@report.complete? || @report.revision != @review.snapshot["revision"])
    if !@draft && @review.snapshot["total"].present?
      @payments = ZakatPayment.for_assessment(@review).order(paid_on: :desc, created_at: :desc).to_a
      @payment_status = ZakatReview::PaymentStatus.new(@review, paid: @payments.sum(&:amount))
    end
  end

  private
    def smart_review
      stage = if params[:defer_issue].present? || params[:smart_account].present?
        "issues"
      elsif request.post?
        params[:smart_step].presence || "result"
      else
        "discover"
      end
      deferred = Array(params[:smart_deferred]) + [ params[:defer_issue] ].compact
      stage, deferred = "issues", [] if stage == "retry"
      ZakatReview::SmartReview.new(@workspace, stage: stage, deferred: deferred, edit_account: params[:smart_account])
    end

    def prepare_workspace
      @workspace_mode = true
      @market = params[:market].presence || ZakatReview::AccountFacts.new(Current.user).market
      owner_reviews = ZakatReview.where(user: Current.user)
      source = if params[:from].present?
        owner_reviews.find(params[:from]).tap { |review| review.authorized_accounts(Current.user) }
      end
      @date = Date.iso8601(params[:date].presence&.to_s || source&.assessment_date&.iso8601 || Date.current.iso8601)
      raise Date::Error if @date.future?

      source = nil if source && source.assessment_date > @date
      source ||= owner_reviews.where(method_version: [ ZakatReview::METHOD, ZakatReview::LOCAL_PRICE_METHOD, ZakatReview::COVERAGE_METHOD ], assessment_date: ..@date)
        .order(assessment_date: :desc, created_at: :desc).first
      @answers = {}
      if source
        compatible_prices = source.answers["market"] == @market && source.currency == Current.family.currency
        reuse_evidence(source, same_date: source.assessment_date == @date, historical: compatible_prices)
      end
      load_workspace(prior: source, resume: params[:from].present?)
      @answers["accounts"] = @workspace.selections
      @answers["workspace_accounts"] = @workspace.inputs
      normalize_workspace_answers
      include_registered_metals
      currency = Current.family.currency
      @metal_quote = international_market? ? workspace_quote(currency) : ZakatReview::MetalQuote.current(market: @market, currency: currency, date: @date).quote
      @metal_quote_token = ZakatReview::MetalQuote.sign(@metal_quote) if @metal_quote
      answers = ZakatReview::MetalQuote.apply(@answers, quote: @metal_quote, market: @market, currency: currency, date: @date)
      review = ZakatReview.new(user: Current.user, assessment_date: @date, currency: currency, answers: answers,
        method_version: international_market? ? ZakatReview::METHOD : ZakatReview::LOCAL_PRICE_METHOD)
      @report = consistent_read { ZakatReview::Report.new(review, Current.user, preview: true) }
      @workspace.report = @report
    rescue Date::Error
      redirect_to new_zakat_review_path(locale: locale_from_param), alert: t("zakat.issues.date")
    end

    def load_workspace(input: nil, prior: nil, resume: false)
      @workspace = ZakatReview::Workspace.new(accounts: @accounts, viewer: Current.user, date: @date,
        currency: Current.family.currency, prior: prior, input: input, resume: resume)
    end

    def normalize_workspace_answers
      @answers.compact_blank!
      %w[fifo_confirmed calendar_confirmed cash_pool_complete historical_local_confirmed quote_normalized quote_confirmed].each do |field|
        @answers.delete(field) unless @answers[field] == "1"
      end
      if @answers.values_at("gold_price", "silver_price").none?(&:present?)
        @answers = @answers.except("quote_market", "quote_date", "quote_currency", "quote_unit", "gold_purity",
          "silver_purity", "quote_source", "quote_confirmed", "quote_normalized")
      end
    end

    def include_registered_metals
      @manual_lots = @workspace.review_metals(Array(@answers["metal_lots"]))
      registered = @workspace.registered_metals
      @answers["registered_metal_account_ids"] = registered.pluck("account_id") if registered.any?
      lots = @manual_lots + registered
      if lots.any?
        @answers["metal_lots"] = lots
      else
        @answers.delete("metal_lots")
      end
    end

    def workspace_account_flags
      %w[ownership_changed cash_available value_confirmed trade_intent capital_confirmed collectible]
    end

    def workspace_quote(currency)
      Rails.cache.fetch([ "zakat", "dashboard_quote", currency, @date ], expires_in: 3.minutes) do
        ZakatReview::MetalQuote.international(currency: currency, date: @date)
      end
    end

    def dated_assets
      @dated_assets ||= ZakatReview::DatedAssets.new(accounts: @accounts, date: @date).rows
    end

    def international_market?
      @market == ZakatReview::MetalQuote::INTERNATIONAL
    end

    def consistent_read(&block)
      options = ZakatReview.connection.transaction_open? ? {} : { isolation: :repeatable_read }
      ZakatReview.transaction(**options, &block)
    end

    def load_review
      @review = ZakatReview.where(user: Current.user).find(params[:id])
    end

    def load_accounts
      @accounts = Current.user.accessible_accounts.historical.alphabetically.to_a
    end

    def reuse_evidence(prior, same_date:, historical: false)
      excluded = %w[confirmed fifo_confirmed calendar_confirmed cash_pool_complete metal_quote historical_fx quote_issue
        gold_grams gold_recent silver_grams silver_recent gold_price silver_price]
      same_pricing = same_date && prior.currency == Current.family.currency && prior.answers["market"] == @market
      unless same_pricing
        excluded += %w[quote_market quote_date quote_currency quote_unit gold_purity silver_purity quote_confirmed quote_normalized
          quote_source]
        unless historical
          excluded += %w[historical_market historical_currency historical_prices historical_assets historical_ceiling historical_start
            historical_end historical_source historical_local_confirmed]
        end
      end
      excluded += %w[historical_prices historical_ceiling quote_confirmed quote_market quote_date] unless prior.recorded_pricing?
      @answers = prior.answers.except(*excluded).deep_dup
      if (registered = @answers.delete("registered_metal_account_ids"))
        Array(@answers["metal_lots"]).reject! { |lot| registered.include?(lot["account_id"]) }
      end
      if same_pricing && prior.recorded_pricing?
        prior.answers.dig("metal_quote", "records")&.each do |metal, record|
          @answers["#{metal}_price"] = record["amount"] if record["type"] == "manual"
        end
      end
      @legacy_metals = prior.answers.values_at("gold_grams", "silver_grams").any? { |weight| weight.to_d.positive? }
      accessible = @accounts.map(&:id).to_set
      @answers.fetch("accounts", {}).keep_if { |id, _| accessible.include?(id) }.each_value do |input|
        input.delete("cash_available")
        input.delete("value_confirmed") unless same_date
      end
      Array(@answers["metal_lots"]).reject! { |lot| lot["account_id"].present? && !accessible.include?(lot["account_id"]) }
      @date = prior.assessment_date if same_date
    end
end
