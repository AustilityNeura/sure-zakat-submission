class ZakatReview::AccountFacts
  KEY = "zakat_account_facts"
  CLASSIFICATIONS_KEY = "zakat_asset_classifications"
  MARKET_KEY = "zakat_price_market"
  CLASSIFIABLE_TYPES = %w[Property Vehicle OtherAsset].freeze
  METAL_FIELDS = %w[metal weight purity purity_unit purpose share acquired_on acquisition_method disposals].freeze
  FIELDS = %w[kind share ownership_changed opening_lots acquisition_dates spending_sources income_treatments
    acquired_on acquisition_method trade_intent capital_origin capital_on capital_evidence funding_entry
    sale_entry capital_confirmed holdings_treatment].freeze

  def initialize(user)
    @user = user
  end

  def on(account, date)
    history = dated_records(records, account, date)
    effective_on, recorded = history.last
    facts = recorded.to_h.dup
    classification = classification_on(account, date)
    classification_date, kind = classification.values_at("effective_on", "kind")
    if kind && (!effective_on || classification_date >= effective_on) && kind != facts["kind"]
      facts = facts.slice("share", "ownership_changed").merge("kind" => kind)
    end
    if history.filter_map { |_, entry| entry["share"].presence&.to_d }.uniq.many?
      facts["ownership_changed"] = "1"
    end
    facts
  end

  def market
    @user.preferences.to_h.fetch(MARKET_KEY, ZakatReview::MetalQuote::INTERNATIONAL)
  end

  def classification_on(account, date)
    effective_on, fields = dated_records(classifications, account, date).last
    fields.to_h.merge("effective_on" => effective_on)
  end

  def save_classification(account, input)
    kind = input["kind"].presence
    return true unless kind
    return false unless CLASSIFIABLE_TYPES.include?(account.accountable_type)
    return false unless (ZakatReview::ASSET_TREATMENTS.fetch(account.accountable_type) + [ "unknown" ]).include?(kind)

    effective_on = Date.iso8601(input["effective_on"].to_s)
    return false unless (Date.new(1900)..Date.current).cover?(effective_on)

    @user.with_lock do
      @user.family.accounts.writable_by(@user).find(account.id)
      history = classifications.deep_dup
      fields = { "kind" => kind }.merge(kind == "metal" ? input.slice(*METAL_FIELDS).compact_blank : {})
      return true if classification_on(account, effective_on).except("effective_on") == fields

      history[account.id] ||= {}
      history[account.id][effective_on.iso8601] = fields
      @user.update!(preferences: @user.preferences.to_h.merge(CLASSIFICATIONS_KEY => history))
    end
  rescue Date::Error
    false
  end

  def save_market(market)
    return false unless market == ZakatReview::MetalQuote::INTERNATIONAL || ZakatReview::MetalQuote.valid_market?(market)

    @user.with_lock do
      @user.update!(preferences: @user.preferences.to_h.merge(MARKET_KEY => market))
    end
  end

  def save(account, date, input)
    @user.with_lock do
      @user.accessible_accounts.historical.find(account.id)
      history = records.deep_dup
      history[account.id] ||= {}
      history[account.id][date.iso8601] = input.slice(*FIELDS)
      @user.update!(preferences: @user.preferences.to_h.merge(KEY => history))
    end
  end

  private
    def dated_records(history, account, date)
      history.fetch(account.id, {}).select { |effective, _| effective <= date.iso8601 }.sort
    end

    def classifications
      @user.preferences.to_h.fetch(CLASSIFICATIONS_KEY, {})
    end

    def records
      @user.preferences.to_h.fetch(KEY, {})
    end
end
