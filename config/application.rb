require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Wonbikok
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # 한국어 서비스 — 기본 로캘 ko
    config.i18n.default_locale = :ko

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # 한국 시간 서비스 — Rails 표준 시간대를 KST로 고정한다.
    # Date.current·Time.current, Solid Queue 반복 작업 일정(config/recurring.yml), 리마인더 발송 허용 시간(9~17시, MSG-006)의 기준이다.
    # (Dockerfile의 TZ는 프로세스 시간대일 뿐이며 Rails의 Time.zone은 여기서만 정해진다)
    config.time_zone = "Seoul"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
