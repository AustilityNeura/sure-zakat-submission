module SelfHostable
  extend ActiveSupport::Concern

  REDIS_HEALTH_CACHE_KEY = "self_hostable/redis_connected"

  included do
    helper_method :self_hosted?, :self_hosted_first_login?

    prepend_before_action :verify_self_host_config
  end

  private
    def self_hosted?
      Rails.configuration.app_mode.self_hosted?
    end

    def self_hosted_first_login?
      self_hosted? && User.count.zero?
    end

    def verify_self_host_config
      return unless self_hosted?

      # Special handling for Redis configuration error page
      if controller_name == "pages" && action_name == "redis_configuration_error"
        # If Redis is now working, redirect to home
        if redis_connected?
          Rails.configuration.x.local_preview.health_cache&.delete(REDIS_HEALTH_CACHE_KEY)
          redirect_to root_path, notice: t("concerns.self_hostable.redis_configured")
        end

        return
      end

      unless redis_connected_for_request?
        redirect_to redis_configuration_error_path
      end
    end

    def redis_connected_for_request?
      cache = Rails.configuration.x.local_preview.health_cache
      return redis_connected? unless cache

      cache.fetch(REDIS_HEALTH_CACHE_KEY, expires_in: 5.seconds) { redis_connected? }
    end

    def redis_connected?
      Redis.new.ping
      true
    rescue Redis::CannotConnectError
      false
    end
end
