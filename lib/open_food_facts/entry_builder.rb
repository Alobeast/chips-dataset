module OpenFoodFacts
  # Turns one product of the Open Food Facts JSON exports into a dataset entry.
  #
  # The result holds either the entry, or the reason why the product was rejected.
  # The entry format is a contract with ChipsGuessr, whose Products::Importer reads it as is.
  # The taxonomy is the parsed countries.json of Open Food Facts.
  class EntryBuilder
    CATEGORY = "en:crisps"
    IMAGES_URL = "https://images.openfoodfacts.org/images/products"
    IMAGE_SIZE = "400"
    FOLDER_CODE_LENGTH = 13
    WORLD = "world"

    # Fixes on top of the taxonomy: the UK is "UK" there, and the French overseas
    # departments belong to France.
    ISO_FIXES = { "UK" => "GB", "RE" => "FR", "GP" => "FR", "MQ" => "FR" }.freeze

    Result = Data.define(:entry, :rejection)

    def self.call(product, taxonomy:)
      new(product, taxonomy:).call
    end

    def initialize(product, taxonomy:)
      @product = product
      @taxonomy = taxonomy
    end

    def call
      reason = rejection
      Result.new(entry: reason ? nil : entry, rejection: reason)
    end

    private
      def rejection
        if !crisps? then :not_crisps
        elsif name.empty? then :no_name
        elsif lang.empty? then :no_lang
        elsif brand.nil? then :no_brand
        elsif front_lang.nil? then :no_front_photo
        elsif iso_codes.empty? then :no_country
        end
      end

      # The order of the keys is part of the contract.
      def entry
        {
          "code" => code,
          "name" => name,
          "lang" => lang,
          "brand" => brand,
          "image_url" => image_url,
          "iso_codes" => iso_codes
        }
      end

      def crisps?
        Array(@product["categories_tags"]).include?(CATEGORY)
      end

      def code
        @product["code"]
      end

      def name
        @product["product_name"].to_s.strip
      end

      def lang
        @product["lang"].to_s
      end

      # brands is free text, "Tostitos, Frito-Lay": keep the first one that is not empty.
      def brand
        @product["brands"].to_s.split(",").map(&:strip).find { |brand| !brand.empty? }
      end

      def image_url
        rev = fronts.dig(front_lang, "rev")
        "#{IMAGES_URL}/#{image_folder}/front_#{front_lang}.#{rev}.#{IMAGE_SIZE}.jpg"
      end

      # The code padded to 13 digits, split 3/3/3/rest.
      def image_folder
        code.rjust(FOLDER_CODE_LENGTH, "0").match(/\A(...)(...)(...)(.*)\z/).captures.join("/")
      end

      # The language of the product, else the first other one by code.
      def front_lang
        fronts.key?(lang) ? lang : fronts.keys.min
      end

      # The front photos that exist in the wanted size, by language.
      def fronts
        (@product.dig("images", "selected", "front") || {})
          .select { |_lang, front| front.dig("sizes", IMAGE_SIZE) }
      end

      def iso_codes
        Array(@product["countries_tags"])
          .filter_map { |tag| @taxonomy.dig(tag, "country_code_2", "en") }
          .reject { |country_code| country_code == WORLD }
          .map { |country_code| ISO_FIXES.fetch(country_code, country_code) }
          .uniq.sort
      end
  end
end
