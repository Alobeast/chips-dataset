require "json"
require "open_food_facts/delta_file"
require "time"

module OpenFoodFacts
  # How far the dataset is up to date (data/state.json): the date of the export of the last
  # rebuild, and the last delta applied since (nil after a rebuild).
  class State < Data.define(:exported_at, :last_delta)
    class MissingError < StandardError; end

    def self.load(path)
      raise MissingError, "#{path} is missing: run bin/rebuild first" unless File.exist?(path)

      state = JSON.parse(File.read(path, encoding: Encoding::UTF_8))
      last_delta = state.fetch("last_delta")
      new(
        exported_at: Time.iso8601(state.fetch("exported_at")),
        last_delta: last_delta && DeltaFile.parse(last_delta)
      )
    end

    def initialize(exported_at:, last_delta: nil)
      super
    end

    # Every edit before this date is in the dataset.
    def point
      last_delta ? last_delta.ends_at : exported_at
    end

    def after(delta)
      with(last_delta: delta)
    end

    def write(path)
      state = { "exported_at" => exported_at.utc.iso8601, "last_delta" => last_delta&.name }
      File.write(path, "#{JSON.pretty_generate(state)}\n", encoding: Encoding::UTF_8)
    end
  end
end
