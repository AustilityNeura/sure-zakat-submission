class ZakatReview::SmartReview
  STAGES = %w[discover issues metals result].freeze
  HISTORY_FIELDS = %w[opening_lots acquisition_dates spending_sources income_treatments].freeze
  QUOTE_FIELDS = %w[market gold_price silver_price quote_source quote_market quote_date quote_currency quote_unit
    gold_purity silver_purity quote_confirmed quote_normalized].freeze
  EVIDENCE_FIELDS = %w[historical_market historical_currency historical_local_confirmed historical_prices historical_assets
    historical_ceiling historical_start historical_end historical_source fifo_confirmed calendar_confirmed cash_pool_complete].freeze

  attr_reader :stage, :issue, :deferred

  def initialize(workspace, stage:, deferred:, edit_account: nil)
    @workspace = workspace
    keys = workspace.issues.map { |entry| key(entry) }
    @deferred = Array(deferred).intersection(keys)
    @issue = workspace.issues.find { |entry| !@deferred.include?(key(entry)) }
    @stage = STAGES.include?(stage) ? stage : "discover"
    if (asset = workspace.assets.find { |row| row.account.id == edit_account })
      @issue = ZakatReview::Workspace::Issue.new(:edit_account, asset.account.name, "zakat-account-#{asset.account.id}", asset.amount, asset.account.currency)
    end
    @stage = "result" if @stage == "issues" && !issue
  end

  def key(entry = issue)
    "#{entry.target}:#{entry.key}"
  end

  def stages
    STAGES.reject do |entry|
      (entry == "issues" && !issue && @workspace.issues.empty?) || (entry == "metals" && stage != "metals")
    end
  end

  def account_id
    issue&.target&.match(/\Azakat-(?:account|history)-(.+)\z/)&.captures&.first if stage == "issues"
  end

  def editor
    return unless stage == "issues"
    return :prices if issue.target == "zakat-prices"
    return :registered_metal if issue.key == :asset_metal && account_id
    return :metals if issue.target == "zakat-metals"
    return :evidence unless account_id
    return :history if issue.target.start_with?("zakat-history-")
    return :ownership if issue.key.in?(%i[ownership asset_share])
    return :classification if issue.key.in?(%i[classification unsupported])
    return :cash_available if issue.key == :brokerage_availability
    return :value_confirmed if issue.key == :asset_valuation
    :account
  end

  def account_fields(edited_id, fields)
    return fields unless account_id == edited_id

    case editor
    when :ownership then fields.except("share")
    when :classification then fields.except("kind")
    when :history then fields.except(*HISTORY_FIELDS)
    when :cash_available, :value_confirmed then fields.except(editor.to_s)
    when :account then fields.slice(*HISTORY_FIELDS)
    else fields
    end
  end

  def review_fields(answers)
    fields = answers.slice(*QUOTE_FIELDS, *EVIDENCE_FIELDS)
    fields = fields.except(*QUOTE_FIELDS) if editor == :prices
    fields = fields.except(*EVIDENCE_FIELDS) if editor == :evidence
    fields
  end
end
