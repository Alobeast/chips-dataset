require "test_helper"
require "stringio"
require "tmpdir"
require "zlib"
require "open_food_facts/dataset"
require "open_food_facts/delta_file"
require "open_food_facts/pending_deltas"
require "open_food_facts/state"
require "open_food_facts/updater"

module OpenFoodFacts
  class UpdaterTest < Minitest::Test
    FIXTURES = File.expand_path("../fixtures/open_food_facts", __dir__)
    BASE_URL = "https://static.openfoodfacts.org/data"
    DEC_27 = "openfoodfacts_products_1798354851_1798440802.json.gz"
    DEC_28 = "openfoodfacts_products_1798440802_1798526776.json.gz"
    DEC_29 = "openfoodfacts_products_1798526776_1798613592.json.gz"

    # Serves files from memory, and records the URLs asked.
    class FakeDownloader
      attr_reader :urls

      def initialize(files)
        @files = files
        @urls = []
      end

      def call(url, path)
        @urls << url
        File.binwrite(path, @files.fetch(url))
      end
    end

    def setup
      @dir = Dir.mktmpdir
      @dataset_path = File.join(@dir, "chips.json")
      @state_path = File.join(@dir, "state.json")
      @output = StringIO.new
      Dataset.new([]).write(@dataset_path)
      after_delta(DEC_27).write(@state_path)
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    # The first delta adds three products, the second one removes the first of them.
    def test_the_pending_deltas_are_applied_oldest_first
      update

      assert_equal %w[5053990199617 6924743927865], codes
      assert_equal after_delta(DEC_29), State.load(@state_path)
    end

    def test_only_the_index_the_taxonomy_and_the_pending_deltas_are_downloaded
      update

      assert_equal(
        [ "#{BASE_URL}/delta/index.txt", "#{BASE_URL}/taxonomies/countries.json",
          "#{BASE_URL}/delta/#{DEC_28}", "#{BASE_URL}/delta/#{DEC_29}" ],
        @downloader.urls
      )
    end

    def test_it_prints_one_line_per_delta_and_a_total
      update

      assert_equal <<~TEXT, @output.string
        2026-12-28 to 2026-12-29: +3 ~0 -0
        2026-12-29 to 2026-12-30: +0 ~0 -1
        Total, 2026-12-28 to 2026-12-30: +3 ~0 -1
      TEXT
    end

    def test_with_nothing_to_apply_no_file_changes
      after_delta(DEC_29).write(@state_path)
      # Another layout, to see whether the files are written again.
      File.write(@dataset_path, "[]")
      File.write(@state_path, JSON.generate(JSON.parse(File.read(@state_path))))
      before = files
      update

      assert_equal before, files
      assert_equal "Nothing to apply: up to date until 2026-12-30\n", @output.string
      assert_equal [ "#{BASE_URL}/delta/index.txt" ], @downloader.urls
    end

    def test_a_gap_changes_no_file
      State.new(exported_at: Time.utc(2026, 12, 1)).write(@state_path)
      before = files

      assert_raises(PendingDeltas::GapError) { update }
      assert_equal before, files
    end

    # The next run starts again from the delta that failed.
    def test_when_a_delta_fails_the_ones_before_it_stay_applied
      assert_raises(JSON::ParserError) { update(DEC_29 => gzip("not json\n")) }

      assert_equal %w[5053990161607 5053990199617 6924743927865], codes
      assert_equal after_delta(DEC_28), State.load(@state_path)
    end

    private
      def update(deltas = {})
        contents = { DEC_28 => fixture("delta.json.gz"), DEC_29 => gzip(removal) }.merge(deltas)
        @downloader = FakeDownloader.new(
          "#{BASE_URL}/delta/index.txt" => "#{DEC_29}\n#{DEC_28}\n#{DEC_27}\n",
          "#{BASE_URL}/taxonomies/countries.json" => fixture("countries.json"),
          **contents.transform_keys { |name| "#{BASE_URL}/delta/#{name}" }
        )
        Updater.call(dataset_path: @dataset_path, state_path: @state_path, downloader: @downloader, output: @output)
      end

      # Pringles 5053990161607, no longer in the crisps category.
      def removal
        product = JSON.parse(File.read(File.join(FIXTURES, "front_in_other_langs.json"), encoding: "UTF-8"))
        "#{JSON.generate(product.merge("categories_tags" => [ "en:snacks" ]))}\n"
      end

      def gzip(text)
        Zlib.gzip(text)
      end

      def fixture(name)
        File.binread(File.join(FIXTURES, name))
      end

      def after_delta(name)
        State.new(exported_at: Time.utc(2026, 12, 20)).after(DeltaFile.parse(name))
      end

      def codes
        Dataset.load(@dataset_path).entries.map { |entry| entry["code"] }
      end

      def files
        [ @dataset_path, @state_path ].map { |path| File.binread(path) }
      end
  end
end
