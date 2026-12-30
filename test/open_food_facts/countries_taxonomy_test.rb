require "test_helper"
require "open_food_facts/countries_taxonomy"

module OpenFoodFacts
  class CountriesTaxonomyTest < Minitest::Test
    include LocaleHelper

    PATH = File.expand_path("../fixtures/open_food_facts/countries.json", __dir__)

    def test_the_taxonomy_gives_the_country_code_of_a_tag
      assert_equal "RE", CountriesTaxonomy.load(PATH).dig("en:reunion", "country_code_2", "en")
    end

    def test_the_taxonomy_is_read_as_utf_8_when_the_locale_is_not_utf_8
      taxonomy = with_us_ascii_locale { CountriesTaxonomy.load(PATH) }

      assert_equal "Réunion", taxonomy.dig("en:reunion", "name", "en")
    end
  end
end
