require "net/http"
require "uri"

module OpenFoodFacts
  # Streams a file over HTTP. The only class that touches the network, so it stays minimal:
  # the retries and the pauses are in Downloader.
  class HttpClient
    TIMEOUT = 60 # seconds

    # Yields the body in chunks when the status is 200. Returns the status.
    def get(url, headers)
      uri = URI(url)
      options = { use_ssl: uri.scheme == "https", open_timeout: TIMEOUT, read_timeout: TIMEOUT }

      Net::HTTP.start(uri.host, uri.port, options) do |http|
        http.ignore_eof = false # A connection cut in the middle of the body is an error.
        http.request_get(uri.request_uri, headers) do |response|
          status = response.code.to_i
          response.read_body { |chunk| yield chunk } if status == 200
          return status
        end
      end
    end
  end
end
