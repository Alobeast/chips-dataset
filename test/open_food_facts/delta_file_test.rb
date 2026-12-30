require "test_helper"
require "open_food_facts/delta_file"

module OpenFoodFacts
  class DeltaFileTest < Minitest::Test
    NAME = "openfoodfacts_products_1798440802_1798526776.json.gz"

    def test_the_name_gives_the_start_and_the_end
      delta = DeltaFile.parse(NAME)

      assert_equal NAME, delta.name
      assert_equal Time.utc(2026, 12, 28, 6, 53, 22), delta.starts_at
      assert_equal Time.utc(2026, 12, 29, 6, 46, 16), delta.ends_at
    end

    def test_a_name_in_another_format_is_an_error
      [
        "",
        "index.txt",
        "openfoodfacts_products_1798440802.json.gz",
        "openfoodfacts_products_1798440802_1798526776.json",
        "../openfoodfacts_products_1798440802_1798526776.json.gz",
        "openfoodfacts_products_1798526776_1798440802.json.gz" # ends before it starts
      ].each do |name|
        error = assert_raises(ArgumentError) { DeltaFile.parse(name) }
        assert_includes error.message, name.inspect
      end
    end
  end
end
