require "test_helper"
require "tmpdir"
require "open_food_facts/dataset"

module OpenFoodFacts
  class DatasetTest < Minitest::Test
    include LocaleHelper

    def test_a_missing_file_is_an_empty_dataset
      in_tmpdir { |path| assert_empty Dataset.load(path).entries }
    end

    # Same layout as the snapshot of ChipsGuessr.
    def test_the_file_is_a_json_array_with_one_entry_per_line_sorted_by_code
      expected = <<~JSON
        [
        \t{"code":"00001422","name":"Chips braisées","lang":"fr","brand":"Lay's","image_url":"https://example.org/1.jpg","iso_codes":["BE","FR"]},
        \t{"code":"0011594202138","name":"Chips braisées","lang":"fr","brand":"Lay's","image_url":"https://example.org/1.jpg","iso_codes":["BE","FR"]}
        ]
      JSON

      assert_equal expected, written(entry("0011594202138"), entry("00001422"))
      assert_equal %w[00001422 0011594202138], JSON.parse(expected).map { |entry| entry["code"] }
    end

    def test_the_same_entries_give_the_same_file_whatever_their_order
      entries = [ entry("1"), entry("2"), entry("3") ]

      assert_equal written(*entries), written(*entries.reverse)
    end

    def test_the_same_entry_gives_the_same_line_whatever_the_order_of_its_keys
      assert_equal written(entry("1")), written(entry("1").to_a.reverse.to_h)
    end

    def test_a_file_loaded_and_written_again_is_identical
      in_tmpdir do |path|
        File.write(path, written(entry("1"), entry("2")))
        before = File.binread(path)
        Dataset.load(path).write(path)

        assert_equal before, File.binread(path)
      end
    end

    def test_a_file_with_accents_is_loaded_and_written_when_the_locale_is_not_utf_8
      in_tmpdir do |path|
        Dataset.new([ entry("1") ]).write(path)
        before = File.binread(path)

        with_us_ascii_locale do
          dataset = Dataset.load(path)
          assert_equal "Chips braisées", dataset.entries.first["name"]
          dataset.write(path)
        end

        assert_equal before, File.binread(path)
      end
    end

    def test_an_empty_dataset_is_written_as_an_empty_array
      assert_equal [], JSON.parse(written)
      assert written.end_with?("]\n")
    end

    def test_the_folder_of_the_file_is_created_when_missing
      Dir.mktmpdir do |dir|
        path = File.join(dir, "data", "chips.json")
        Dataset.new([ entry("1") ]).write(path)

        assert_equal [ entry("1") ], Dataset.load(path).entries
      end
    end

    private
      def entry(code)
        {
          "code" => code,
          "name" => "Chips braisées",
          "lang" => "fr",
          "brand" => "Lay's",
          "image_url" => "https://example.org/1.jpg",
          "iso_codes" => %w[BE FR]
        }
      end

      def written(*entries)
        in_tmpdir do |path|
          Dataset.new(entries).write(path)
          File.read(path, encoding: "UTF-8")
        end
      end

      def in_tmpdir
        Dir.mktmpdir { |dir| yield File.join(dir, "chips.json") }
      end
  end
end
