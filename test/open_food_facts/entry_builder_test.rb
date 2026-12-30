require "test_helper"
require "open_food_facts/entry_builder"

module OpenFoodFacts
  # Fixtures are real products of the December 2026 daily deltas, trimmed to the fields used.
  # A test that needs a case no real product shows changes one field of a fixture.
  class EntryBuilderTest < Minitest::Test
    FIXTURES = File.expand_path("../fixtures/open_food_facts", __dir__)

    # The contract with ChipsGuessr

    def test_a_complete_product_becomes_an_entry
      result = build(fixture("complete"))

      assert_nil result.rejection
      assert_equal(
        {
          "code" => "5053990199617",
          "name" => "Santa's Secret Flavour Limited Edition Potato Crisps",
          "lang" => "en",
          "brand" => "Kellogg's",
          "image_url" => "https://images.openfoodfacts.org/images/products/505/399/019/9617/front_en.26.400.jpg",
          "iso_codes" => %w[GB NO]
        },
        result.entry
      )
    end

    def test_the_keys_of_an_entry_are_in_the_order_of_the_contract
      assert_equal %w[code name lang brand image_url iso_codes], build(fixture("complete")).entry.keys
    end

    # Category

    def test_a_product_outside_the_crisps_category_is_rejected
      assert_rejected :not_crisps, fixture("not_crisps")
    end

    # Name, lang and brand

    def test_the_name_is_stripped
      assert_equal "Salted", build(complete("product_name" => "  Salted \n")).entry["name"]
    end

    def test_a_product_with_no_name_is_rejected
      [ nil, "", "  " ].each { |name| assert_rejected :no_name, complete("product_name" => name) }
    end

    def test_a_product_with_no_lang_is_rejected
      [ nil, "" ].each { |lang| assert_rejected :no_lang, complete("lang" => lang) }
    end

    def test_the_brand_is_the_first_of_the_list_stripped
      assert_equal "Tostitos", build(complete("brands" => " Tostitos , Frito-Lay")).entry["brand"]
    end

    def test_empty_brands_at_the_start_of_the_list_are_skipped
      assert_equal "Lay's", build(complete("brands" => ", Lay's")).entry["brand"]
      assert_equal "Lay's", build(complete("brands" => " , ,Lay's, Walkers")).entry["brand"]
    end

    def test_a_product_with_no_brand_is_rejected
      [ nil, "", "  ", " , " ].each { |brands| assert_rejected :no_brand, complete("brands" => brands) }
    end

    # Front photo

    def test_the_front_photo_in_the_lang_of_the_product_comes_first
      product = fixture("front_in_other_langs").merge("lang" => "ro")

      assert_equal "front_ro.104.400.jpg", photo_of(product)
    end

    # The product is in "nl", its front photos are in en, es, fr and ro.
    def test_without_a_front_photo_in_its_lang_the_first_other_lang_by_code_is_used
      product = fixture("front_in_other_langs")

      assert_equal "front_en.51.400.jpg", photo_of(product)
      assert_equal "front_en.51.400.jpg", photo_of(with_fronts(product, fronts_of(product).to_a.reverse.to_h))
    end

    # The deltas hold both: 26 for some photos, "51" for others.
    def test_a_rev_gives_the_same_url_as_a_number_and_as_a_string
      { 26 => "26", 51 => "51" }.each do |number, string|
        urls = [ number, string ].map do |rev|
          product = fixture("complete")
          fronts = fronts_of(product)
          fronts["en"]["rev"] = rev
          build(with_fronts(product, fronts)).entry["image_url"]
        end

        assert_equal [ "https://images.openfoodfacts.org/images/products/505/399/019/9617/front_en.#{string}.400.jpg" ], urls.uniq
      end
    end

    def test_a_front_photo_with_no_400_px_size_is_ignored
      product = fixture("front_in_other_langs").merge("lang" => "en")
      fronts = fronts_of(product)
      fronts["en"]["sizes"].delete("400")

      assert_equal "front_es.48.400.jpg", photo_of(with_fronts(product, fronts))
    end

    def test_a_product_with_no_front_photo_is_rejected
      assert_rejected :no_front_photo, fixture("no_front_photo")
    end

    def test_a_product_with_no_front_photo_in_400_px_is_rejected
      product = fixture("complete")
      fronts = fronts_of(product)
      fronts.each_value { |front| front["sizes"].delete("400") }

      assert_rejected :no_front_photo, with_fronts(product, fronts)
    end

    # Image folder

    def test_the_folder_of_an_8_digit_code_is_padded_to_13_digits
      assert_equal "000/000/000/1422", folder_of("00001422")
    end

    def test_the_folder_of_a_13_digit_code_is_split_3_3_3_rest
      assert_equal "001/159/420/2138", folder_of("0011594202138")
    end

    def test_the_folder_of_a_14_digit_code_is_not_padded
      assert_equal "100/148/790/12826", folder_of("10014879012826")
    end

    # Countries

    def test_uk_becomes_gb_and_world_is_dropped
      assert_equal %w[GB], iso_codes_for("en:united-kingdom", "en:world")
    end

    def test_french_overseas_departments_become_fr_only_once
      assert_equal %w[FR], iso_codes_for("en:reunion", "en:guadeloupe", "en:martinique", "en:france")
    end

    def test_tags_missing_from_the_taxonomy_are_dropped
      assert_equal %w[FR], iso_codes_for("en:Deutschland", "en:france")
    end

    # Some taxonomy entries, like the European Union, have no country_code_2.
    def test_tags_with_no_country_code_are_dropped
      assert_equal %w[FR], iso_codes_for("en:european-union", "en:france")
    end

    def test_iso_codes_are_sorted
      assert_equal %w[FR MA NL], iso_codes_for("en:netherlands", "en:morocco", "en:france")
    end

    def test_a_product_with_no_country_left_is_rejected
      [ nil, [], [ "en:world" ], [ "en:Deutschland" ] ].each do |tags|
        assert_rejected :no_country, complete("countries_tags" => tags)
      end
    end

    private
      def build(product)
        EntryBuilder.call(product, taxonomy: fixture("countries"))
      end

      def assert_rejected(reason, product)
        result = build(product)

        assert_nil result.entry
        assert_equal reason, result.rejection
      end

      def fixture(name)
        JSON.parse(File.read(File.join(FIXTURES, "#{name}.json"), encoding: "UTF-8"))
      end

      # The complete product, with some fields changed.
      def complete(changes)
        fixture("complete").merge(changes)
      end

      def fronts_of(product)
        product.dig("images", "selected", "front")
      end

      def with_fronts(product, fronts)
        product.merge("images" => { "selected" => { "front" => fronts } })
      end

      def photo_of(product)
        build(product).entry["image_url"].split("/").last
      end

      def folder_of(code)
        build(complete("code" => code)).entry["image_url"][%r{/products/(.+)/front_}, 1]
      end

      def iso_codes_for(*tags)
        build(complete("countries_tags" => tags)).entry["iso_codes"]
      end
  end
end
