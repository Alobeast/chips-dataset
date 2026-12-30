require "open_food_facts/countries_taxonomy"
require "open_food_facts/delta_applier"
require "open_food_facts/pending_deltas"
require "open_food_facts/state"
require "tmpdir"

module OpenFoodFacts
  # Brings the dataset up to date with the daily deltas of Open Food Facts.
  #
  # The state is written after each delta: when one fails, the next run starts again from it.
  class Updater
    BASE_URL = "https://static.openfoodfacts.org/data"
    INDEX_URL = "#{BASE_URL}/delta/index.txt"
    TAXONOMY_URL = "#{BASE_URL}/taxonomies/countries.json"

    def self.call(dataset_path:, state_path:, downloader:, output: $stdout)
      new(dataset_path:, state_path:, downloader:, output:).call
    end

    def initialize(dataset_path:, state_path:, downloader:, output:)
      @dataset_path = dataset_path
      @state_path = state_path
      @downloader = downloader
      @output = output
    end

    def call
      @state = State.load(@state_path)

      Dir.mktmpdir do |dir|
        @dir = dir
        pending = PendingDeltas.call(index: File.read(download(INDEX_URL), encoding: Encoding::UTF_8), state: @state)

        if pending.empty?
          @output.puts "Nothing to apply: up to date until #{day(@state.point)}"
        else
          apply_all(pending)
        end
      end
    end

    private
      def apply_all(deltas)
        @taxonomy = CountriesTaxonomy.load(download(TAXONOMY_URL))
        reports = deltas.map { |delta| apply(delta) }

        @output.puts "Total, #{summary(deltas.first.starts_at, deltas.last.ends_at, reports)}"
      end

      def apply(delta)
        path = download("#{BASE_URL}/delta/#{delta.name}")
        report = DeltaApplier.call(delta_path: path, dataset_path: @dataset_path, taxonomy: @taxonomy)
        File.delete(path)

        @state = @state.after(delta)
        @state.write(@state_path)
        @output.puts summary(delta.starts_at, delta.ends_at, [ report ])
        report
      end

      # "2026-12-28 to 2026-12-29: +3 ~0 -0" (added, updated, removed)
      def summary(from, to, reports)
        added, updated, removed = %i[added updated removed].map { |change| reports.sum(&change) }
        "#{day(from)} to #{day(to)}: +#{added} ~#{updated} -#{removed}"
      end

      def day(time)
        time.strftime("%Y-%m-%d")
      end

      def download(url)
        File.join(@dir, File.basename(url)).tap { |path| @downloader.call(url, path) }
      end
  end
end
