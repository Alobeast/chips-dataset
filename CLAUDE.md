# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

chips-dataset builds a dataset of chips packets from Open Food Facts (OFF). ChipsGuessr
(https://github.com/Alobeast/chipsguessr) consumes it: its `Products::Importer` reads the entries as
is, so the entry format is a contract between the two repositories.

Plain Ruby (no Rails), tested with Minitest.

## Working rules

- Reply in the user's language. Code, identifiers, comments, commit messages and files stay in English.
- New behaviour follows the TDD workflow below.
- A task is done only when `bundle exec rubocop` and `bundle exec rake` are green. The only exception
  is the red step of the TDD workflow.
- Work in small steps and briefly explain your choices: this is a learning project.
- Never commit without the user's explicit approval. Never push: the user does.
- Ask before adding a gem.

## TDD workflow (one brick at a time)

1. **Rules first.** The user defines the expected behaviour in plain words, with concrete
   examples. Don't write tests until the rules are agreed. Deferred ideas become GitHub issues
   (see "Working from issues").
2. **Branch.** Every change (code or docs) goes on a branch from an up-to-date `main`.
   Never commit directly on `main`: it is always green.
3. **Red.** Write only the tests, no implementation. Propose them first (plan mode),
   then run them and show they fail for the right reason (missing class or method,
   not a syntax or setup error). Commit the tests alone: "Add <X> specification tests
   (failing on purpose)".
4. **Green.** Write the simplest code that passes. Never modify `test/`:
   `git diff <red-commit> -- test/` must stay empty. If a test looks wrong, stop and explain.
   Name the constants of the rules. Flag uncovered edge cases instead of handling them.
   Run the test file, then rubocop and the whole suite.
5. **Refactor.** Only while green, without changing behaviour. "Nothing to refactor" is a valid outcome.
6. **Ship.** Commit the implementation separately. Open a PR with `gh`
   (rules + tests-first in the description). The user merges with a merge commit, never squash,
   to keep the red → green history.

## Working from issues

The backlog lives in GitHub Issues, used through `gh` (no MCP server). Labels: `ready` (can be
picked), `data`, `ci`, `bug`.

- **"what's next?"**: list the open issues labelled `ready`
  (`gh issue list --label ready --state open`), with a one-line summary of each.
- **"work on #N"**:
  1. Read the issue (`gh issue view N`).
  2. Branch `N-short-slug` from an up-to-date `main`.
  3. Show the plan and the red tests, then wait for the user's approval.
  4. Red commit, green commit, refactor (TDD workflow above).
  5. Stop with a short report. The user pushes.
  6. Once the branch is pushed, open the PR with `Closes #N` in its description.
- If the issue is unclear, ask in the plan instead of guessing.
- New deferred ideas become issues (`gh issue create`, with a label, not `ready`). The user
  decides what is `ready`.

## Conventions

- Business logic lives in namespaced service objects under `lib/` with a `.call` interface.
- Tests: Minitest only, no network access. OFF fixtures are real products trimmed to the fields used.

## Commands

- `bundle exec rake`: run the tests (`rake test` is the default task)
- `bundle exec ruby -Ilib -Itest test/foo_test.rb`: run a single file
- `bin/rebuild [revision]`: rebuild `data/chips.json` from the Parquet export.
- `bin/update`: apply the daily deltas published since the point in `data/state.json`.
- The user runs both, with `OFF_USER_AGENT` set in their own terminal (the email never goes in the repo or the session).
- `bundle exec rubocop`: lint (rubocop-rails-omakase style; `-a` to autocorrect)
