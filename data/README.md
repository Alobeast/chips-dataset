# Dataset

`chips.json` holds a JSON array, sorted by `code`, with one product per line. The rules and
the licenses are in the [README of the repository](../README.md).

`bin/rebuild` writes it from scratch, then `bin/update` applies the daily deltas to it.
`state.json` records how far it is up to date. Don't edit these files by hand.

## Last full rebuild

- Date: 2026-12-30
- Source: `food.parquet`, https://huggingface.co/datasets/openfoodfacts/product-database
- Export revision: `027bc8b255e09b1a22b8eee0955b1d0065bae507` (2026-12-28T11:39:49.000Z)
- Newest edit in the export: 2026-12-28T05:40:16Z. The deltas are applied from there.
- Country codes: https://static.openfoodfacts.org/data/taxonomies/countries.json, read on the date of the rebuild
- Products at that date: 18378
