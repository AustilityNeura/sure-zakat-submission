require "test_helper"

class ZakatReview::AccountFactsTest < ActiveSupport::TestCase
  test "reuses dated facts without importing present ownership into historical assessments" do
    user = users(:family_admin)
    account = user.accessible_accounts.historical.first!
    earlier = Date.new(2025, 1, 1)
    later = earlier.next_month
    facts = ZakatReview::AccountFacts.new(user)

    facts.save(account, earlier, { "kind" => "cash", "share" => "100", "cash_available" => "1" })
    facts.save(account, later, { "kind" => "rent", "share" => "50", "value_confirmed" => "1" })

    fresh = ZakatReview::AccountFacts.new(user.reload)
    assert_empty fresh.on(account, earlier.prev_day)
    assert_equal({ "kind" => "cash", "share" => "100" }, fresh.on(account, earlier))
    assert_equal({ "kind" => "rent", "share" => "50", "ownership_changed" => "1" }, fresh.on(account, later))
    assert_empty ZakatReview::AccountFacts.new(users(:family_member)).on(account, later)
  end

  test "discovers a registered metal once using its classification on the assessment date" do
    user = users(:family_admin)
    asset = user.family.accounts.create!(name: "Bullion", owner: user, currency: "USD", balance: 7000,
      status: "active", accountable: OtherAsset.new)
    date = Date.new(2025, 6, 1)
    fields = { "kind" => "metal", "metal" => "gold", "weight" => "80", "purity" => "24", "purity_unit" => "karat",
      "share" => "50", "purpose" => "savings", "acquired_on" => "2025-01-01", "acquisition_method" => "purchase" }
    facts = ZakatReview::AccountFacts.new(user)
    assert facts.save_classification(asset, fields.merge("effective_on" => "2025-01-01"))
    assert facts.save_classification(asset, fields.merge("effective_on" => "2025-07-01", "purpose" => "jewelry"))

    workspace = ZakatReview::Workspace.new(accounts: [ asset ], viewer: user.reload, date: date, currency: "USD")
    assert_equal "metal", workspace.inputs.dig(asset.id, "kind")
    assert_equal [ "gold", "savings", "50" ], workspace.registered_metals.sole.values_at("metal", "purpose", "share")
    assert_empty workspace.review_metals([ { "account_id" => asset.id, "metal" => "gold" } ])
    assert_equal "jewelry", facts.classification_on(asset, date.next_month)["purpose"]
    assert_nil facts.classification_on(asset, date.prev_year)["kind"]
    assert_nil ZakatReview::AccountFacts.new(users(:family_member)).classification_on(asset, date)["kind"]
  end
end
