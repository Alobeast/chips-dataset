require "test_helper"
require "tempfile"
require "zlib"
require "open_food_facts/delta_reader"

module OpenFoodFacts
  class DeltaReaderTest < Minitest::Test
    include LocaleHelper

    DELTA = File.expand_path("../fixtures/open_food_facts/delta.json.gz", __dir__)

    def test_each_line_of_the_delta_is_a_product_in_the_order_of_the_file
      codes = DeltaReader.new(DELTA).map { |product| product["code"] }

      assert_equal %w[5053990161607 5053990199617 6924743927865 0000200003145 8710438392418], codes
    end

    def test_names_are_read_as_utf_8
      assert_includes DeltaReader.new(DELTA).map { |product| product["product_name"] }, "Chips porc braisé"
    end

    def test_names_are_read_as_utf_8_when_the_locale_is_not_utf_8
      names = with_us_ascii_locale { DeltaReader.new(DELTA).map { |product| product["product_name"] } }

      assert_includes names, "Chips porc braisé"
    end

    # The first product comes out before the invalid second line is parsed.
    def test_the_delta_is_read_line_by_line
      Tempfile.create([ "delta", ".json.gz" ]) do |file|
        Zlib::GzipWriter.open(file.path) { |gz| gz.write(%({"code":"1"}\nnot json\n)) }

        assert_equal({ "code" => "1" }, DeltaReader.new(file.path).first)
        assert_raises(JSON::ParserError) { DeltaReader.new(file.path).to_a }
      end
    end
  end
end
