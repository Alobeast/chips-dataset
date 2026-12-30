require "open_food_facts/delta_file"

module OpenFoodFacts
  # Chooses the deltas to apply, the oldest first: those that end after the state's point.
  #
  # Together they must cover everything since that point. Otherwise some edits would be
  # lost silently, and only a full rebuild can fix it.
  class PendingDeltas
    class GapError < StandardError; end

    def self.call(index:, state:)
      new(index:, state:).call
    end

    def initialize(index:, state:)
      @index = index
      @state = state
    end

    def call
      raise GapError, "The index lists no delta" if deltas.empty?

      pending = deltas.select { |delta| delta.ends_at > @state.point }
      check_for_gaps(pending)
      pending
    end

    private
      def deltas
        @deltas ||= @index.lines(chomp: true)
          .reject { |line| line.strip.empty? }
          .map { |line| DeltaFile.parse(line) }
          .sort_by(&:starts_at)
      end

      def check_for_gaps(pending)
        pending.reduce(@state.point) do |covered_until, delta|
          if delta.starts_at > covered_until
            raise GapError, "No delta covers #{covered_until} to #{delta.starts_at}: run bin/rebuild"
          end

          delta.ends_at
        end
      end
  end
end
