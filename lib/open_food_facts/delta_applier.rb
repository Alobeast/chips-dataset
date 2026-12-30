require "open_food_facts/dataset"
require "open_food_facts/delta_reader"
require "open_food_facts/entry_builder"

module OpenFoodFacts
  # Applies an Open Food Facts delta to the dataset file.
  #
  # The file is written once, at the end: when a line of the delta is invalid, the error
  # goes up and nothing is written.
  class DeltaApplier
    # rejections counts every rejected product of the delta by reason, whether or not it
    # was in the dataset.
    Report = Data.define(:added, :updated, :removed, :unchanged, :rejections)

    def self.call(delta_path:, dataset_path:, taxonomy:)
      new(delta_path:, dataset_path:, taxonomy:).call
    end

    def initialize(delta_path:, dataset_path:, taxonomy:)
      @delta_path = delta_path
      @dataset_path = dataset_path
      @taxonomy = taxonomy
    end

    def call
      @dataset = Dataset.load(@dataset_path)
      @changes = Hash.new(0)
      @rejections = Hash.new(0)

      DeltaReader.new(@delta_path).each { |product| apply(product) }
      @dataset.write(@dataset_path)

      report
    end

    private
      def apply(product)
        result = EntryBuilder.call(product, taxonomy: @taxonomy)

        if result.entry
          save(result.entry)
        else
          reject(product["code"], result.rejection)
        end
      end

      def save(entry)
        @changes[change_for(entry)] += 1
        @dataset.save(entry)
      end

      def change_for(entry)
        case @dataset[entry["code"]]
        when nil then :added
        when entry then :unchanged
        else :updated
        end
      end

      def reject(code, reason)
        @rejections[reason] += 1
        @changes[:removed] += 1 if @dataset.remove(code)
      end

      def report
        Report.new(
          added: @changes[:added],
          updated: @changes[:updated],
          removed: @changes[:removed],
          unchanged: @changes[:unchanged],
          rejections: @rejections.to_h
        )
      end
  end
end
