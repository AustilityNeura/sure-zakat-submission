class ZakatReview::Workspace
  Row = Data.define(:asset, :input, :state)
  Issue = Data.define(:key, :name, :target, :amount, :currency)
  REQUIRED_SHARE = %w[cash rent trade receivable].freeze
  QUOTE_ISSUES = %i[quote gold_quote silver_quote quote_market quote_exchange local_quote_inputs].freeze
  HISTORY_ISSUES = %i[hawl_balance hawl_hawl_unknown hawl_ownership hawl_evidence hawl_income
    hawl_fifo hawl_exchange hawl_ledger_currency].freeze

  attr_reader :date, :inputs, :assets
  attr_accessor :report

  def initialize(accounts:, viewer:, date:, currency:, prior: nil, input: nil, resume: false)
    @date, @currency = date, currency
    @facts = ZakatReview::AccountFacts.new(viewer)
    @classifications = accounts.to_h { |account| [ account.id, @facts.classification_on(account, date) ] }
    @assets = ZakatReview::DatedAssets.new(accounts: accounts, date: date).rows
    known = @assets.map { |row| row.account.id }.to_set
    @assets += accounts.filter_map do |account|
      next if known.include?(account.id) || !account.status.in?(Account::VISIBLE_STATUSES)
      next if account.created_at.to_date > date && @classifications.dig(account.id, "kind") != "metal"

      ZakatReview::DatedAssets::Row.new(account: account, date: nil, amount: nil, cash: nil, holdings: nil)
    end
    @assets.sort_by! { |row| [ row.account.name.downcase, row.account.id ] }
    previous = prior&.answers&.then { |answers| answers.fetch("workspace_accounts", answers.fetch("accounts", {})) } || {}
    @inputs = assets.to_h do |asset|
      account = asset.account
      saved = previous.fetch(account.id, {}).dup
      saved.delete("cash_available") if resume
      saved = saved.except("value_confirmed", "cash_available", "collectible") if prior&.assessment_date != date
      profile = @facts.on(account, date)
      if !resume && profile["kind"] && profile["kind"] != saved["kind"]
        saved = saved.slice("share", "ownership_changed")
      end
      defaults = resume ? profile.merge(saved) : saved.merge(profile)
      facts = input ? input.fetch(account.id, {}).dup : defaults
      facts["ownership_changed"] = "1" if profile["ownership_changed"] == "1"
      [ account.id, { "kind" => suggested_kind(account) }.merge(facts) ]
    end
  end

  def registered_metals
    @registered_metals ||= assets.filter_map do |asset|
      account = asset.account
      next unless inputs.dig(account.id, "kind") == "metal"

      lot = registered_metal_details(account)
      next unless lot.values_at("metal", "weight", "purity", "purpose", "share").all?(&:present?)

      parsed = ZakatReview::MetalLots.new(inputs: [ lot ], date: date, accounts: [ account ], opening_dates: {})
      lot if parsed.lots.any?
    rescue ZakatReview::MetalLots::Invalid
      nil
    end
  end

  def registered_metal_details(account)
    @classifications.fetch(account.id).slice(*ZakatReview::AccountFacts::METAL_FIELDS)
      .merge("account_id" => account.id, "label" => account.name, "unit" => "g")
  end

  def review_metals(manual_lots)
    registered_ids = registered_metals.pluck("account_id").to_set
    manual_lots.reject do |lot|
      id = lot["account_id"]
      registered_ids.include?(id) || inputs.dig(id, "kind") == "excluded"
    end
  end

  def metal_investment_ids
    investments = assets.map(&:account).select(&:investment?)
    typed_ids = investments.select { |account| account.subtype == "gold" }.map(&:id)
    held_ids = Holding.where(account: investments, date: date).where("qty > 0").joins(:security)
      .where(securities: { asset_sub_class: "precious_metal" }).distinct.pluck(:account_id)
    (typed_ids | held_ids).to_set
  end

  def selections
    assets.filter_map do |asset|
      input = inputs.fetch(asset.account.id)
      [ asset.account.id, input ] unless input_state(asset.account, input)
    end.to_h
  end

  def complete?
    report&.complete? && issues.empty? && (!report.scoped? || report.calculation.total.positive?)
  end

  def estimate
    return unless report&.complete? || report&.verified_subtotal?

    total = report.calculation.total
    total if total.positive? || (complete? && !report.scoped?)
  end

  def saveable_evidence?
    report&.evidence_saveable? || inputs.values.any? { |input| input.except("kind").any? || input["kind"].present? }
  end

  def remember(account_id, effective_on)
    asset = assets.find { |row| row.account.id == account_id }
    input = inputs[account_id]
    return false unless asset && effective_on && effective_on <= date && input["kind"] != "excluded" && !input_state(asset.account, input)

    @facts.save(asset.account, effective_on, input)
  end

  def rows
    @rows ||= build_rows
  end

  def build_rows
    assessed = report&.rows.to_a.index_by { |row| row[:id] }
    assets.map do |asset|
      input = inputs.fetch(asset.account.id)
      state = input_state(asset.account, input)
      row = assessed[asset.account.id]
      state ||= if row&.dig(:classification).in?(%i[exempt debt disposed])
        :exempt
      elsif row&.dig(:classification) == :metal
        :included
      elsif asset.date.nil? || row&.dig(:balance).nil?
        :verification
      elsif asset.date < date && !row[:kind].in?(%w[cash rent])
        :outdated
      elsif row[:unknown]&.positive? || row[:classification].in?(%i[insufficient religious_review outside_scope])
        :verification
      elsif row[:pending]&.positive? && row[:mature].to_d.zero?
        :pending
      else
        :included
      end
      Row.new(asset, input, state)
    end
  end
  private :build_rows

  def issues
    @issues ||= build_issues
  end

  def build_issues
    model = report&.issues.to_a.filter_map do |key, name|
      next if key.in?(%i[attestation empty hawl_hawl_unknown])

      asset = assets.find { |row| row.account.name == name } if name
      if asset
        id = asset.account.id
        target = key.in?(HISTORY_ISSUES) && inputs.dig(id, "kind").in?(%w[cash rent]) ? "history" : "account"
        Issue.new(key, asset.account.name, "zakat-#{target}-#{id}", asset.amount, asset.account.currency)
      else
        target = if key.in?(QUOTE_ISSUES)
          "zakat-prices"
        elsif key.to_s.start_with?("metal_")
          "zakat-metals"
        else
          "zakat-evidence"
        end
        Issue.new(key, name, target, nil, nil)
      end
    end
    missing = assets.filter_map do |asset|
      account = asset.account
      state = input_state(account, inputs.fetch(account.id))
      Issue.new(state, account.name, "zakat-account-#{account.id}", asset.amount, account.currency) if state && state != :excluded
    end
    unknown = if report&.issues&.any? { |key, _| key == :hawl_hawl_unknown }
      assets.filter_map do |asset|
        amount = report.hawl&.rows&.dig(asset.account.id, :unknown)
        next unless amount&.positive?

        Issue.new(:hawl_hawl_unknown, asset.account.name, "zakat-history-#{asset.account.id}", amount, asset.account.currency)
      end
    end
    missing + model + Array(unknown)
  end
  private :build_issues

  def hawl_values
    return {} unless report&.calculation

    values = report.reviewed_values
    missing = assets.select do |asset|
      state = input_state(asset.account, inputs.fetch(asset.account.id))
      state && state != :excluded
    end
    missing_value = missing.sum { |asset| asset.amount.abs } if missing.all? { |asset| asset.account.currency == @currency && asset.amount }
    { mature: values[:mature], pending: values[:pending], unresolved: missing_value && values[:unresolved] + missing_value }
  end

  def hawl_distribution
    values = hawl_values
    return {} if values.empty? || values.values.any?(&:nil?)

    total = values.values.sum
    return {} unless total.positive?

    values.transform_values { |value| (value * 100 / total).round }
  end

  private
    def suggested_kind(account)
      return "cash" if account.depository?
      "debt" if ZakatReview::ASSET_TREATMENTS[account.accountable_type] == [ "debt" ]
    end

    def input_state(account, input)
      kind = input["kind"]
      return :excluded if kind == "excluded"
      return :classification if kind.blank? || kind == "unknown"
      return :unsupported if !ZakatReview::ASSET_TREATMENTS.fetch(account.accountable_type, []).include?(kind) || kind == "specialized"
      :ownership if kind.in?(REQUIRED_SHARE) && !(input["share"].to_s.match?(/\A\d{1,3}(?:\.\d{1,8})?\z/) && input["share"].to_d.between?(BigDecimal("0.00000001"), 100))
    end
end
