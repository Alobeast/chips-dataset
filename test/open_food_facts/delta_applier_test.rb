require "test_helper"
require "tmpdir"
require "zlib"
require "open_food_facts/dataset"
require "open_food_facts/delta_applier"
require "open_food_facts/entry_builder"

module OpenFoodFacts
  # delta.json.gz holds five real products of the December 2026 deltas, trimmed to the
  # fields used: three that give an entry, one with no front photo, one that is not crisps.
  class DeltaApplierTest < Minitest::Test
    FIXTURES = File.expand_path("../fixtures/open_food_facts", __dir__)
    DELTA = File.join(FIXTURES, "delta.json.gz")
    TAXONOMY = JSON.parse(File.read(File.join(FIXTURES, "countries.json"), encoding: "UTF-8")).freeze

    PRINGLES = "5053990161607"
    SANTA = "5053990199617"
    BRAISE = "6924743927865"
    NO_FRONT_PHOTO = "0000200003145"
    NOT_CRISPS = "8710438392418"
    NOT_IN_DELTA = "0011594202138"

    def setup
      @dir = Dir.mktmpdir
      @path = File.join(@dir, "chips.json")
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def test_a_product_that_is_not_in_the_dataset_is_added
      report = apply

      assert_equal [ PRINGLES, SANTA, BRAISE ], codes
      assert_equal "Pringles Paprika", find(PRINGLES)["name"]
      assert_equal 3, report.added
    end

    def test_a_product_already_in_the_dataset_is_replaced
      save entry(SANTA, "name" => "Old name")
      report = apply

      assert_equal "Santa's Secret Flavour Limited Edition Potato Crisps", find(SANTA)["name"]
      assert_equal 1, codes.count(SANTA)
      assert_equal 1, report.updated
    end

    def test_a_rejected_product_is_removed_from_the_dataset
      save entry(NO_FRONT_PHOTO), entry(NOT_CRISPS)
      report = apply

      refute_includes codes, NO_FRONT_PHOTO
      refute_includes codes, NOT_CRISPS
      assert_equal 2, report.removed
    end

    def test_a_rejected_product_that_is_not_in_the_dataset_is_ignored
      report = apply

      refute_includes codes, NO_FRONT_PHOTO
      refute_includes codes, NOT_CRISPS
      assert_equal 0, report.removed
    end

    def test_an_entry_that_is_not_in_the_delta_is_kept
      save entry(NOT_IN_DELTA)
      apply

      assert_equal entry(NOT_IN_DELTA), find(NOT_IN_DELTA)
    end

    # Every rejected product of the delta counts, removed from the dataset or not.
    def test_the_report_counts_each_case_and_the_rejections_by_reason
      apply
      save find(BRAISE), entry(SANTA), entry(NO_FRONT_PHOTO), entry(NOT_IN_DELTA)
      report = apply

      assert_equal(
        { added: 1, updated: 1, removed: 1, unchanged: 1, rejections: { no_front_photo: 1, not_crisps: 1 } },
        report.to_h
      )
    end

    def test_applying_the_same_delta_twice_changes_nothing_the_second_time
      save entry(SANTA), entry(NO_FRONT_PHOTO)
      apply
      after_first = File.binread(@path)
      report = apply

      assert_equal after_first, File.binread(@path)
      assert_equal [ 0, 0, 0, 3 ], [ report.added, report.updated, report.removed, report.unchanged ]
    end

    def test_an_invalid_line_fails_and_leaves_the_file_as_it_was
      save entry(SANTA)
      before = File.binread(@path)

      assert_raises(JSON::ParserError) { apply(delta_with_an_invalid_last_line) }
      assert_equal before, File.binread(@path)
    end

    def test_an_invalid_line_does_not_create_the_file
      assert_raises(JSON::ParserError) { apply(delta_with_an_invalid_last_line) }
      refute_path_exists @path
    end

    private
      def apply(delta_path = DELTA)
        DeltaApplier.call(delta_path:, dataset_path: @path, taxonomy: TAXONOMY)
      end

      def save(*entries)
        Dataset.new(entries).write(@path)
      end

      def entries
        Dataset.load(@path).entries
      end

      def codes
        entries.map { |entry| entry["code"] }
      end

      def find(code)
        entries.find { |entry| entry["code"] == code }
      end

      def entry(code, changes = {})
        {
          "code" => code,
          "name" => "Chips",
          "lang" => "fr",
          "brand" => "Brand",
          "image_url" => "https://example.org/1.jpg",
          "iso_codes" => %w[FR]
        }.merge(changes)
      end

      # The valid products come first: they must not be saved either.
      def delta_with_an_invalid_last_line
        path = File.join(@dir, "invalid.json.gz")
        valid = Zlib::GzipReader.open(DELTA, &:read)
        Zlib::GzipWriter.open(path) { |gz| gz.write(valid, %({"code":"123",\n)) }
        path
      end
  end
end
