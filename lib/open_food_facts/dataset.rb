require "fileutils"
require "json"
require "open_food_facts/entry_builder"

module OpenFoodFacts
  # The dataset file: a JSON array with one entry per line, sorted by code.
  #
  # The same entries always give the same bytes, because the daily commit relies on git diff.
  # The layout is the one of the ChipsGuessr snapshot.
  class Dataset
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

    # Atomic: the file is renamed into place once complete, so a killed process never
    # leaves a truncated dataset. The temporary file is in the same folder, because a
    # rename is atomic only within one file system.
    def write(path)
      temporary_path = "#{path}.tmp"

      FileUtils.mkdir_p(File.dirname(path))
      File.write(temporary_path, content, encoding: Encoding::UTF_8)
      File.rename(temporary_path, path)
    end

    private
      def content
        lines = entries.map { |entry| "\t#{JSON.generate(entry.slice(*EntryBuilder::KEYS))}" }
        "[\n#{lines.join(",\n")}\n]\n"
      end
  end
end
