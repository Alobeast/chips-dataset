require "open_food_facts/http_client"

module OpenFoodFacts
  # Downloads files from Open Food Facts politely: it names itself, pauses between two
  # downloads, and waits longer and longer when the server answers 429 (too many requests).
  class Downloader
    class Error < StandardError; end

    PAUSE = 2 # seconds
    RETRY_WAITS = [ 10, 30, 90 ].freeze # seconds
    OK = 200
    TOO_MANY_REQUESTS = 429

    def initialize(user_agent:, http: HttpClient.new, wait: ->(seconds) { sleep(seconds) })
      raise ArgumentError, "The User-Agent is empty" if user_agent.to_s.strip.empty?

      @headers = { "User-Agent" => user_agent }
      @http = http
      @wait = wait
      @started = false
    end

    def call(url, path)
      @wait.call(PAUSE) if @started
      @started = true

      status = download(url, path)
      RETRY_WAITS.each do |seconds|
        break unless status == TOO_MANY_REQUESTS

        @wait.call(seconds)
        status = download(url, path)
      end

      raise Error, "#{url} answered #{status}" unless status == OK
    end

    private
      # Written chunk by chunk: the whole body is never in memory.
      def download(url, path)
        File.open(path, "wb") do |file|
          @http.get(url, @headers) { |chunk| file.write(chunk) }
        end
      end
  end
end
