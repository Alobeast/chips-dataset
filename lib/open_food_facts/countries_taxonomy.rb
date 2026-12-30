require "json"

module OpenFoodFacts
  # The countries taxonomy of Open Food Facts (countries.json), which EntryBuilder uses to
  # turn country tags into ISO codes.
  module CountriesTaxonomy
    def self.load(path)
      JSON.parse(File.read(path, encoding: Encoding::UTF_8))
    end
  end
end
