require "test_helper"
require "tmpdir"
require "open_food_facts/dataset"
require "open_food_facts/rebuilder"

module OpenFoodFacts
  class RebuilderTest < Minitest::Test
    include LocaleHelper

    FIXTURES = File.expand_path("../fixtures/open_food_facts", __dir__)
    ROWS = File.join(FIXTURES, "parquet_rows.jsonl")
    TAXONOMY = JSON.parse(File.read(File.join(FIXTURES, "countries.json"), encoding: "UTF-8")).freeze

    PLAYABLE = %w[5053990161607 5053990199617 6924743927865]

    def setup
      @dir = Dir.mktmpdir
      @path = File.join(@dir, "chips.json")
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def test_the_dataset_holds_the_entries_of_the_rows
      rebuild

      assert_equal PLAYABLE, codes
      assert_equal "Chips porc braisé", Dataset.load(@path)["6924743927865"]["name"]
    end

    def test_the_dataset_is_rebuilt_from_scratch
      Dataset.new([ { "code" => "0011594202138", "name" => "Gone from Open Food Facts" } ]).write(@path)
      rebuild

      assert_equal PLAYABLE, codes
    end

    def test_the_report_gives_the_count_and_the_rejections_by_reason
      assert_equal({ count: 3, rejections: { no_front_photo: 2, no_name: 1 } }, rebuild.to_h)
    end

    def test_an_invalid_row_fails_and_leaves_the_file_as_it_was
      rebuild
      before = File.binread(@path)
      rows = File.join(@dir, "rows.jsonl")
      File.write(rows, "#{File.read(ROWS, encoding: "UTF-8").lines.first}not json\n")

      assert_raises(JSON::ParserError) { rebuild(rows) }
      assert_equal before, File.binread(@path)
    end

    def test_rows_are_read_as_utf_8_when_the_locale_is_not_utf_8
      with_us_ascii_locale { rebuild }

      assert_equal "Chips porc braisé", Dataset.load(@path)["6924743927865"]["name"]
    end

    private
      def rebuild(rows_path = ROWS)
        Rebuilder.call(rows_path:, dataset_path: @path, taxonomy: TAXONOMY)
      end

      def codes
        Dataset.load(@path).entries.map { |entry| entry["code"] }
      end
  end
end
