require "test_helper"
require "open_food_facts/entry_builder"
require "open_food_facts/parquet_adapter"

module OpenFoodFacts
  # parquet_rows.jsonl holds real crisps rows of the Parquet export of 2026-12-28, as DuckDB
  # writes them. Each keeps its front photos and two other images.
  class ParquetAdapterTest < Minitest::Test
    FIXTURES = File.expand_path("../fixtures/open_food_facts", __dir__)
    ROWS = File.readlines(File.join(FIXTURES, "parquet_rows.jsonl"), encoding: "UTF-8")
      .map { |line| JSON.parse(line) }.to_h { |row| [ row["code"], row ] }

    SANTA = "5053990199617"
    PRINGLES = "5053990161607"
    NO_FRONT_PHOTO = "0000200003145"
    NO_MAIN_NAME = "4018077712975"
    FRONT_WITHOUT_LANG = "0028400083133"

    # The same product, from the Parquet export and from a delta.
    def test_a_row_becomes_the_product_of_the_delta_format
      assert_equal fixture("complete"), adapt(SANTA)
    end

    def test_the_name_is_the_main_one_whatever_its_place_in_the_list
      names = [ { "lang" => "fr", "text" => "Autre" }, { "lang" => "main", "text" => "Principal" } ]

      assert_equal "Principal", ParquetAdapter.call(row(SANTA).merge("product_name" => names))["product_name"]
    end

    # The row has a name in "en" only: a delta has no product_name in that case.
    def test_a_row_with_no_main_name_has_no_name
      assert_nil adapt(NO_MAIN_NAME)["product_name"]
      assert_equal :no_name, build(adapt(NO_MAIN_NAME)).rejection
    end

    def test_every_front_photo_is_kept_by_lang_with_its_rev_and_sizes
      fronts = fronts_of(adapt(PRINGLES))

      assert_equal({ "en" => 51, "es" => 48, "fr" => 53, "ro" => 104 }, fronts.transform_values { |front| front["rev"] })
      assert_equal({ "h" => 400, "w" => 355 }, fronts["en"]["sizes"]["400"])
    end

    def test_a_row_with_no_front_photo_has_none
      assert_empty fronts_of(adapt(NO_FRONT_PHOTO))
      assert_equal :no_front_photo, build(adapt(NO_FRONT_PHOTO)).rejection
    end

    # A few old photos have the key "front": without a lang, their URL can't be built.
    def test_a_front_photo_with_no_lang_is_ignored
      assert_empty fronts_of(adapt(FRONT_WITHOUT_LANG))
    end

    # DuckDB writes a missing size as null.
    def test_a_front_photo_whose_400_px_size_is_null_is_not_usable
      without_400 = row(SANTA)
      without_400["images"].each { |image| image["sizes"]["400"] = nil }

      assert_equal :no_front_photo, build(ParquetAdapter.call(without_400)).rejection
    end

    # The Parquet column is an integer today; the deltas hold both.
    def test_a_rev_gives_the_same_url_as_a_number_and_as_a_string
      urls = [ 26, "26" ].map do |rev|
        changed = row(SANTA)
        changed["images"].find { |image| image["key"] == "front_en" }["rev"] = rev
        build(ParquetAdapter.call(changed)).entry["image_url"]
      end

      assert_equal [ "https://images.openfoodfacts.org/images/products/505/399/019/9617/front_en.26.400.jpg" ], urls.uniq
    end

    private
      # A copy, so that a test can change it.
      def row(code)
        JSON.parse(JSON.generate(ROWS.fetch(code)))
      end

      def adapt(code)
        ParquetAdapter.call(row(code))
      end

      def build(product)
        EntryBuilder.call(product, taxonomy: fixture("countries"))
      end

      def fronts_of(product)
        product.dig("images", "selected", "front")
      end

      def fixture(name)
        JSON.parse(File.read(File.join(FIXTURES, "#{name}.json"), encoding: "UTF-8"))
      end
  end
end
