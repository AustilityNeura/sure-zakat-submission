require "test_helper"

class LocalizeTest < ActionDispatch::IntegrationTest
  test "uses Accept-Language top locale on login when supported" do
    get new_session_url, headers: { "Accept-Language" => "fr-CA,fr;q=0.9" }
    assert_response :success
    assert_select "button", text: /Se connecter/i
  end

  test "falls back to English when Accept-Language is unsupported" do
    get new_session_url, headers: { "Accept-Language" => "ru-RU,ru;q=0.9" }
    assert_response :success
    assert_select "button", text: /Войти/i
  end

  test "uses Accept-Language for onboarding when user locale is not set" do
    sign_in users(:family_admin)

    get preferences_onboarding_url, headers: { "Accept-Language" => "es-ES,es;q=0.9" }
    assert_response :success
    assert_select "h1", text: /Configura tus preferencias/i
  end

  test "falls back to family locale when Accept-Language is unsupported" do
    sign_in users(:family_admin)

    get preferences_onboarding_url, headers: { "Accept-Language" => "ru-RU,ru;q=0.9" }
    assert_response :success
    assert_select "h1", text: /Настройте ваши предпочтения/i
  end

  test "respects user locale override even when Accept-Language differs" do
    user = users(:family_admin)
    user.update!(locale: "fr")
    sign_in user

    get preferences_onboarding_url, headers: { "Accept-Language" => "es-ES,es;q=0.9" }
    assert_response :success
    assert_select "h1", text: /Configurez vos préférences/i
  end

  test "switches locale when locale param is provided" do
    sign_in users(:family_admin)

    get preferences_onboarding_url(locale: "fr")
    assert_response :success
    assert_select "h1", text: /Configurez vos préférences/i
  end

  test "ignores invalid locale param and uses family locale" do
    sign_in users(:family_admin)

    get preferences_onboarding_url(locale: "invalid_locale")
    assert_response :success
    assert_select "h1", text: /Configure your preferences/i
  end

  test "Arabic uses the saved language preference across the website" do
    user = users(:family_admin)
    user.family.update!(locale: "ar")
    user.update!(locale: nil)
    sign_in user

    get settings_preferences_path(locale: "ar"), headers: { "Accept-Language" => "ar-JO,ar;q=0.9" }
    assert_response :success
    assert_select "html[lang=en][dir=ltr]"
    assert_select "style[data-arabic-font]", count: 0
    assert_nil user.reload.locale

    patch user_path(user), params: { user: { locale: "ar", redirect_to: "preferences" } }
    assert_redirected_to settings_preferences_path
    follow_redirect!
    assert_response :success
    assert_select "html[lang=ar][dir=rtl]"
    assert_select "h1", text: I18n.t("settings.preferences.show.page_title", locale: :ar, fallback: false)
    assert_select "select[name='user[locale]'] option[value=ar][selected]"
    assert_select "style[data-arabic-font][data-turbo-track=reload]", count: 1

    [ root_path, accounts_path, transactions_path, reports_path(locale: "en") ].each do |path|
      get path, headers: { "Accept-Language" => "en" }
      assert_response :success
      assert_select "html[lang=ar][dir=rtl]"
      assert_select "style[data-arabic-font][data-turbo-track=reload]", count: 1
    end
    assert_select "nav a[href=?]", transactions_path,
      text: I18n.t("layouts.application.nav.transactions", locale: :ar, fallback: false)

    patch user_path(user), params: { user: { locale: "en", redirect_to: "preferences" } }
    assert_redirected_to settings_preferences_path
    follow_redirect!
    assert_select "html[lang=en][dir=ltr]"
    assert_select "style[data-arabic-font]", count: 0
  end

  test "falls back to default timezone and logs a warning when family timezone is unrecognized" do
    user = users(:family_admin)
    # A deliberately nonexistent zone name, standing in for a stale/renamed IANA
    # value slipping past validation (e.g. the historical "Europe/Kiev" ->
    # "Europe/Kyiv" rename, or a migration that never ran). We can't use a real
    # legacy alias like "Europe/Kiev" here: whether tzinfo still recognizes it
    # depends on the host's installed tzdata version, which would make this
    # test non-deterministic across machines/CI.
    user.family.update_column(:timezone, "Invalid/Timezone")
    sign_in user

    assert_difference "DebugLogEntry.count", 1 do
      get root_url
    end

    assert_response :success

    entry = DebugLogEntry.order(:created_at).last
    assert_equal "warn", entry.level
    assert_includes entry.message, "Invalid/Timezone"
    assert_equal user.family, entry.family
  end

  test "does not log when family timezone is valid" do
    user = users(:family_admin)
    user.family.update_column(:timezone, "America/New_York")
    sign_in user

    assert_no_difference "DebugLogEntry.count" do
      get root_url
    end

    assert_response :success
  end

  test "does not log again on a second request within the debounce window" do
    user = users(:family_admin)
    user.family.update_column(:timezone, "Invalid/Timezone")
    sign_in user

    # The test environment's cache store is :null_store (config/environments/test.rb),
    # which never actually caches anything -- every write is a no-op and every
    # key looks nonexistent. Swap in a real store for this test so the
    # debounce lease (Rails.cache.write unless_exist:) is meaningfully
    # exercised instead of trivially passing.
    original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new

    assert_difference "DebugLogEntry.count", 1 do
      get root_url
      get root_url
      get root_url
    end

    assert_response :success
  ensure
    Rails.cache = original_cache
  end
end
