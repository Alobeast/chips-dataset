module OpenFoodFacts
  # Turns a row of the Parquet export into a product in the format of the deltas, the one
  # EntryBuilder reads. It only changes the format: every rule stays in EntryBuilder.
  class ParquetAdapter
    SAME_FIELDS = %w[code lang brands categories_tags countries_tags].freeze
    MAIN_NAME = "main"
    FRONT_KEY_PREFIX = "front_"

    def self.call(row)
      new(row).call
    end

    def initialize(row)
      @row = row
    end

    def call
      @row.slice(*SAME_FIELDS).merge(
        "product_name" => main_name,
        "images" => { "selected" => { "front" => fronts } }
      )
    end

    private
      # product_name is a list of {lang, text}, where "main" is the name in the product's lang.
      def main_name
        main = @row["product_name"].find { |name| name["lang"] == MAIN_NAME }
        main && main["text"]
      end

      # images is a list whose keys are "front_fr", "nutrition_fr"...
      def fronts
        @row["images"]
          .select { |image| image["key"].start_with?(FRONT_KEY_PREFIX) }
          .to_h { |image| [ image["key"].delete_prefix(FRONT_KEY_PREFIX), image.slice("rev", "sizes") ] }
      end
  end
end
