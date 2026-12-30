require "json"
require "open_food_facts/dataset"
require "open_food_facts/entry_builder"
require "open_food_facts/parquet_adapter"

module OpenFoodFacts
  # Writes the dataset file from scratch, from the crisps rows of the Parquet export
  # (one JSON row per line). The entries already in the file are dropped.
  class Rebuilder
    Report = Data.define(:count, :rejections)

    def self.call(rows_path:, dataset_path:, taxonomy:)
      new(rows_path:, dataset_path:, taxonomy:).call
    end

    def initialize(rows_path:, dataset_path:, taxonomy:)
      @rows_path = rows_path
      @dataset_path = dataset_path
      @taxonomy = taxonomy
    end

    def call
      @dataset = Dataset.new([])
      @rejections = Hash.new(0)

      File.foreach(@rows_path, encoding: Encoding::UTF_8) { |line| add(JSON.parse(line)) }
      @dataset.write(@dataset_path)

      Report.new(count: @dataset.entries.size, rejections: @rejections.to_h)
    end

    private
      def add(row)
        result = EntryBuilder.call(ParquetAdapter.call(row), taxonomy: @taxonomy)

        if result.entry
          @dataset.save(result.entry)
        else
          @rejections[result.rejection] += 1
        end
      end
  end
end
