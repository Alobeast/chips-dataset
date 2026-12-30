require "json"
require "zlib"

module OpenFoodFacts
  # The products of an Open Food Facts delta (.json.gz, one product per line).
  # Read line by line: the whole file is never in memory.
  class DeltaReader
    include Enumerable

    def initialize(path)
      @path = path
    end

    def each
      Zlib::GzipReader.open(@path, external_encoding: Encoding::UTF_8) do |gzip|
        gzip.each_line { |line| yield JSON.parse(line) }
      end
    end
  end
end
