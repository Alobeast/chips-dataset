require "minitest/autorun"
require "json"

module LocaleHelper
  # Runs the block as on a machine whose locale is not UTF-8, like a scheduled runner can be.
  def with_us_ascii_locale
    previous_encoding = Encoding.default_external
    previous_verbose, $VERBOSE = $VERBOSE, nil # Ruby warns when default_external changes.
    Encoding.default_external = "US-ASCII"
    yield
  ensure
    Encoding.default_external = previous_encoding
    $VERBOSE = previous_verbose
  end
end
