require "fileutils"
require "json"

module OpenFoodFacts
  # The dataset file: a JSON array with one entry per line, sorted by code.
  #
  # The same entries always give the same bytes, because the daily commit relies on git diff.
  # The layout is the one of the ChipsGuessr snapshot.
  class Dataset
    # The keys of EntryBuilder's entries, in the order of the contract with ChipsGuessr.
    KEYS = %w[code name lang brand image_url iso_codes].freeze

    def self.load(path)
      new(File.exist?(path) ? JSON.parse(File.read(path, encoding: Encoding::UTF_8)) : [])
    end

    def initialize(entries)
      @entries_by_code = entries.to_h { |entry| [ entry["code"], entry ] }
    end

    def entries
      @entries_by_code.values.sort_by { |entry| entry["code"] }
    end

    def [](code)
      @entries_by_code[code]
    end

    # Adds the entry, or replaces the one with the same code.
    def save(entry)
      @entries_by_code[entry["code"]] = entry
    end

    # Returns the removed entry, or nil.
    def remove(code)
      @entries_by_code.delete(code)
    end

    def write(path)
      lines = entries.map { |entry| "\t#{JSON.generate(entry.slice(*KEYS))}" }

      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "[\n#{lines.join(",\n")}\n]\n", encoding: Encoding::UTF_8)
    end
  end
end
