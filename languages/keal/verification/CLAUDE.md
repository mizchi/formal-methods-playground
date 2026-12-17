# Rust -> Lean verification

Formal verification (Lean 4) of Rust code translated by Charon + Aeneas, in a
[Keal](https://github.com/QED-it/keal) project. The README covers the pipeline.

## Working style

Be compact. No redundant or trivial info.

Plain ASCII punctuation in all prose and docs: `-` not an em dash, `->` not an arrow.

## Keal

`keal --help` lists the commands, `keal COMMAND --help` each one's options. `keal` is installed,
not part of this repo. Before each push:

```sh
keal check
```

## Extraction

`vendor/` is unversioned and outlives branch switches. `keal fetch repos` (run by `keal extract`)
resets each repo to its pin and re-applies `patches/pre/`, but untracked files survive. After
switching branches, check `git -C vendor/<repo> status --short`: patches are staged; any `??` or
unstaged edit is a leftover.

`docs/gap-report.md` is the inventory of what did not translate, written by `keal extract`;
commit only a full run's. Closing a gap: the `extract-pre` skill, `extract-post` as fallback.
