module OpenFoodFacts
  # A delta listed in index.txt. Its name holds the timestamps of its start and its end.
  DeltaFile = Data.define(:name, :starts_at, :ends_at) do
    def self.parse(name)
      match = /\Aopenfoodfacts_products_(\d+)_(\d+)\.json\.gz\z/.match(name)
      starts_at, ends_at = match.captures.map { |timestamp| Time.at(timestamp.to_i).utc } if match
      raise ArgumentError, "Not a delta name: #{name.inspect}" unless match && starts_at < ends_at

      new(name:, starts_at:, ends_at:)
    end
  end
end
