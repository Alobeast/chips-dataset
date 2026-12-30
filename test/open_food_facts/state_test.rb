require "test_helper"
require "tmpdir"
require "open_food_facts/delta_file"
require "open_food_facts/state"

module OpenFoodFacts
  class StateTest < Minitest::Test
    EXPORTED_AT = Time.utc(2026, 12, 28, 5, 40, 16)
    DELTA = DeltaFile.parse("openfoodfacts_products_1798440802_1798526776.json.gz")

    def test_after_a_rebuild_the_point_is_the_export_date
      assert_equal EXPORTED_AT, State.new(exported_at: EXPORTED_AT).point
    end

    def test_after_a_delta_the_point_is_the_end_of_the_delta
      assert_equal DELTA.ends_at, State.new(exported_at: EXPORTED_AT).after(DELTA).point
    end

    def test_the_file_is_readable_and_ends_with_a_newline
      expected = <<~JSON
        {
          "exported_at": "2026-12-28T05:40:16Z",
          "last_delta": "openfoodfacts_products_1798440802_1798526776.json.gz"
        }
      JSON

      in_tmpdir do |path|
        State.new(exported_at: EXPORTED_AT).after(DELTA).write(path)
        assert_equal expected, File.read(path, encoding: "UTF-8")
      end
    end

    def test_a_state_written_then_loaded_is_the_same
      [ State.new(exported_at: EXPORTED_AT), State.new(exported_at: EXPORTED_AT).after(DELTA) ].each do |state|
        in_tmpdir do |path|
          state.write(path)
          assert_equal state, State.load(path)
        end
      end
    end

    def test_a_missing_file_is_an_error_that_says_to_rebuild
      in_tmpdir do |path|
        error = assert_raises(State::MissingError) { State.load(path) }
        assert_includes error.message, "bin/rebuild"
      end
    end

    private
      def in_tmpdir
        Dir.mktmpdir { |dir| yield File.join(dir, "state.json") }
      end
  end
end
