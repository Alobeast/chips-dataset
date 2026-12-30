require "test_helper"
require "tmpdir"
require "open_food_facts/downloader"

module OpenFoodFacts
  class DownloaderTest < Minitest::Test
    URL = "https://example.org/file"

    # Answers with the given [status, chunks], one per request. Like the real client, it
    # yields the body in chunks only when the status is 200, and returns the status.
    class FakeHttp
      attr_reader :requests

      def initialize(*responses)
        @responses = responses
        @requests = []
      end

      def get(url, headers)
        @requests << [ url, headers ]
        status, chunks = @responses.shift
        chunks.each { |chunk| yield chunk } if status == 200
        status
      end
    end

    def setup
      @dir = Dir.mktmpdir
      @path = File.join(@dir, "file")
      @waits = []
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def test_the_body_is_written_to_the_file_chunk_by_chunk
      downloader([ 200, [ "ab", "\xFF".b, "cd" ] ]).call(URL, @path)

      assert_equal "ab\xFFcd".b, File.binread(@path)
    end

    def test_the_user_agent_is_sent
      downloader([ 200, [] ]).call(URL, @path)

      assert_equal [ [ URL, { "User-Agent" => "test/0.1" } ] ], @http.requests
    end

    def test_an_empty_user_agent_is_refused
      [ nil, "", " " ].each { |user_agent| assert_raises(ArgumentError) { Downloader.new(user_agent:) } }
    end

    def test_there_is_a_pause_between_two_downloads_but_not_before_the_first
      downloader = downloader([ 200, [] ], [ 200, [] ], [ 200, [] ])

      downloader.call(URL, @path)
      assert_empty @waits

      2.times { downloader.call(URL, @path) }
      assert_equal [ 2, 2 ], @waits
    end

    def test_a_429_is_retried_with_growing_waits
      downloader([ 429, [] ], [ 429, [] ], [ 200, [ "ok" ] ]).call(URL, @path)

      assert_equal [ 10, 30 ], @waits
      assert_equal "ok", File.read(@path)
    end

    def test_it_fails_after_four_429
      error = assert_raises(Downloader::Error) { downloader(*Array.new(5) { [ 429, [] ] }).call(URL, @path) }

      assert_equal [ 10, 30, 90 ], @waits
      assert_equal 4, @http.requests.size
      assert_includes error.message, "429"
      assert_includes error.message, URL
    end

    def test_another_error_fails_at_once
      [ 403, 404, 500 ].each do |status|
        error = assert_raises(Downloader::Error) { downloader([ status, [] ]).call(URL, @path) }

        assert_includes error.message, status.to_s
        assert_empty @waits
        assert_equal 1, @http.requests.size
      end
    end

    private
      def downloader(*responses)
        @http = FakeHttp.new(*responses)
        Downloader.new(user_agent: "test/0.1", http: @http, wait: ->(seconds) { @waits << seconds })
      end
  end
end
