require "test_helper"
require "open_food_facts/delta_file"
require "open_food_facts/pending_deltas"
require "open_food_facts/state"

module OpenFoodFacts
  # The three latest lines of the real index.txt of 2026-12-30, the latest first.
  class PendingDeltasTest < Minitest::Test
    DEC_27 = "openfoodfacts_products_1798354851_1798440802.json.gz" # ends 2026-12-28 06:53:22
    DEC_28 = "openfoodfacts_products_1798440802_1798526776.json.gz" # ends 2026-12-29 06:46:16
    DEC_29 = "openfoodfacts_products_1798526776_1798613592.json.gz" # ends 2026-12-30 06:53:12
    INDEX = "#{DEC_29}\n#{DEC_28}\n#{DEC_27}\n"

    def test_after_a_delta_the_next_ones_are_pending_the_oldest_first
      assert_equal [ DEC_28, DEC_29 ], pending(INDEX, after_delta(DEC_27))
    end

    def test_the_order_of_the_index_does_not_matter
      assert_equal [ DEC_28, DEC_29 ], pending(INDEX.lines.rotate.join, after_delta(DEC_27))
    end

    # Timestamps of different lengths: sorted as strings, "9..." would come after "1...".
    def test_deltas_are_sorted_by_date_not_by_name
      early = "openfoodfacts_products_999999000_999999900.json.gz"
      late = "openfoodfacts_products_999999900_1000000800.json.gz"
      latest = "openfoodfacts_products_1000000800_1000001700.json.gz"
      state = State.new(exported_at: Time.at(999_999_500))

      assert_equal [ early, late, latest ], pending("#{latest}\n#{late}\n#{early}\n", state)
    end

    def test_after_a_rebuild_the_delta_that_covers_the_export_date_is_pending
      assert_equal [ DEC_27, DEC_28, DEC_29 ], pending(INDEX, exported(Time.utc(2026, 12, 28, 5, 40, 16)))
      assert_equal [ DEC_28, DEC_29 ], pending(INDEX, exported(Time.utc(2026, 12, 28, 11, 39, 49)))
    end

    def test_nothing_is_pending_when_the_state_is_up_to_date
      assert_empty pending(INDEX, after_delta(DEC_29))
      assert_empty pending(INDEX, exported(Time.utc(2026, 12, 30, 12)))
    end

    def test_a_state_older_than_the_oldest_delta_is_an_error_that_says_to_rebuild
      error = assert_raises(PendingDeltas::GapError) { pending(INDEX, exported(Time.utc(2026, 12, 27, 7, 0, 50))) }

      assert_includes error.message, "bin/rebuild"
    end

    def test_a_state_at_the_very_start_of_the_oldest_delta_is_not_a_gap
      assert_equal [ DEC_27, DEC_28, DEC_29 ], pending(INDEX, exported(Time.utc(2026, 12, 27, 7, 0, 51)))
    end

    def test_a_delta_missing_in_the_middle_is_a_gap
      assert_raises(PendingDeltas::GapError) { pending("#{DEC_29}\n#{DEC_27}\n", exported(Time.utc(2026, 12, 28))) }
    end

    def test_an_empty_index_is_a_gap
      assert_raises(PendingDeltas::GapError) { pending("\n", after_delta(DEC_29)) }
    end

    def test_an_unknown_line_in_the_index_is_an_error
      assert_raises(ArgumentError) { pending("#{INDEX}<html>\n", after_delta(DEC_27)) }
    end

    private
      def pending(index, state)
        PendingDeltas.call(index:, state:).map(&:name)
      end

      def exported(time)
        State.new(exported_at: time)
      end

      def after_delta(name)
        exported(Time.utc(2026, 12, 20)).after(DeltaFile.parse(name))
      end
  end
end
