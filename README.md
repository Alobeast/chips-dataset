# chips-dataset

A dataset of chips (crisps) packets from around the world: name, language, brand, front photo and
countries of sale. It feeds [ChipsGuessr](https://github.com/Alobeast/chipsguessr), a GeoGuessr for
bags of chips.

The dataset is [`data/chips.json`](data/chips.json): a JSON array with one product per line, sorted by
`code`. [`data/README.md`](data/README.md) gives the export it was last rebuilt from.

## Source and attribution

The data comes from [Open Food Facts](https://openfoodfacts.org), a collaborative food products
database: the products of its `en:crisps` category that have a name, a brand, a front photo and at
least one country of sale.

If you use this dataset, you must credit the source, for example:

> Contains data from [Open Food Facts](https://openfoodfacts.org), available under the
> [Open Database License](https://opendatacommons.org/licenses/odbl/1.0/).

## Photos

The dataset only links to the photos, which stay hosted by Open Food Facts. They are under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). If you show one, credit it:

> Photo: Open Food Facts contributors, CC BY-SA 3.0

The license covers the photo itself. Package designs and logos can still have their own rights.

## Licenses

| What | License |
|---|---|
| The data (the dataset, and the Open Food Facts extracts used as test fixtures) | [Open Database License (ODbL) 1.0](LICENSE) |
| The code (everything else) | [MIT](LICENSE-MIT) |

## Automated commits

Dataset updates are meant to be committed by a scheduled GitHub Action under the name of the
maintainer, Aloïs Beard. Those commits are automated, not written by hand.

## Development

Ruby is pinned to the same exact version in `.mise.toml` ([mise](https://mise.jdx.dev)) and
`.ruby-version` (read by the CI): change both together.

```sh
mise install
bundle install
bundle exec rake      # tests
bundle exec rubocop   # lint
```

`bin/rebuild` rebuilds the dataset from the full Open Food Facts export. It needs curl and DuckDB
(`brew install duckdb`). Open Food Facts asks for a User-Agent with a contact email:

```sh
OFF_USER_AGENT="chips-dataset/0.1 (contact email)" bin/rebuild              # latest export
OFF_USER_AGENT="chips-dataset/0.1 (contact email)" bin/rebuild <revision>   # a given export
```

`bin/update` then applies the daily Open Food Facts deltas published since, from the point recorded in
`data/state.json`. The deltas are kept 14 days: after that, run `bin/rebuild` again.

```sh
OFF_USER_AGENT="chips-dataset/0.1 (contact email)" bin/update
```
