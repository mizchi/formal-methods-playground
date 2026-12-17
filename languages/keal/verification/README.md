# Rust -> Lean verification of formal-methods-playground

> Vendored into formal-methods-playground at `languages/keal/verification/`
> (2026-12-17, Keal v0.1.0 trial; see `../README.md` for the probe write-up).
> Keal expects a verification project to be a git repo of its own, so this
> directory was bootstrapped in scratch against the playground commit that
> added `languages/keal/seat-limit/`, then copied in. Consequences:
> `repos.lock` pins this same repository at that commit (fetchable once the
> branch is pushed), and `.github/workflows/keal.yml` here is inert —
> GitHub only runs workflows at the repository root. Everything below is
> the README Keal generated, unchanged.

A [Keal](https://github.com/QED-it/keal) project: a reproducible pipeline that translates Rust to
Lean 4 for proofs about the source itself. Charon lowers Rust to LLBC (borrows made explicit),
Aeneas turns LLBC into pure Lean functions. The source and the toolchain are pinned, so
re-running it on a new commit re-derives the model instead of inviting drift. Whatever falls outside Aeneas's supported
subset is not silently lost: it surfaces as a named hole in a committed inventory,
`docs/gap-report.md`.

Applied to the crate `seat-limit` of [formal-methods-playground](file:///home/hatch/workspace/repos/formal-methods-playground): Lean library `SeatLimit`, bootstrapped at
`9d68f62f2a6a` with the target `SeatLimit` = `crate::reserve_seat, crate::seats_left`. `repos.lock` holds the current pin,
`targets.toml` the targets.

## Pipeline

```
                    repos.lock + patches/pre/   the pinned source, with Rust rewrites
                                |
                          targets.toml          named items in; std and dependencies opaque
                                |  charon
                              LLBC
                                |  aeneas
              +-----------------+-----------------+
              v                                   v
    Types.lean, Funs.lean        {Types,Funs}External_Template.lean
     the extracted model           the named holes: what the model
              |                         calls but cannot see
              |                                   |
              |                       {Types,Funs}External.lean
              |                      hand-written: axiomatized,
              |                         or a Lean definition
              |                                   |
              +-----------------+-----------------+
                                v
             proofs about the model, kernel-checked
```

- **The boundary is chosen up front.** Extraction starts from named items (Charon's
  `--start-from`) with dependency crates opaque, so the cut lands at a clean type seam and each
  target's LLBC stays small enough for Aeneas.
- **The holes come named.** Aeneas's `-split-files` emits `*External_Template.lean`, listing
  exactly what to supply. Fills go in the committed `*External.lean` beside them: `keal
  extract` starts a missing one as the template's axioms.
- **Gaps are closed on the record.** A pre-patch rewrites the Rust before Charon, a post-patch
  the Lean after Aeneas; each names its gap on a `Gap:` line, listed in the inventory.

## Setup

Works on macOS and Linux. Prerequisites, installed once:

- `rustup` - provides Charon's pinned Rust nightly automatically.
- `elan` - Lean toolchain manager (installs Lean v4.35.0, pinned by `lean-toolchain`).
- `opam` (2.5+) - OCaml package manager for Aeneas; setup creates an `aeneas-<pin>` switch
  (OCaml 5.3.0) whose only repository is a pinned opam-repository commit, so the resolved
  package set cannot drift. Projects on the same pin share it.
- GNU `make` >= 4 - the default `make` on Linux; on macOS `brew install make` provides `gmake`.
- `python` >= 3.11, and `keal` itself: see [Keal](https://github.com/QED-it/keal#install).

System libraries (e.g. `gmp` for zarith) are installed by opam through the platform's package
manager. A clone of the project builds from the pinned commits:

```sh
keal setup              # both stages, in order
keal setup toolchain    # 1. fetch vendor/, build Charon + Aeneas (Rust + OCaml)
keal setup lean         # 2. Mathlib cache, extraction, lake build
```

`keal` is installed once per machine and works on whichever project it is called in, at that
project's pins; `keal --help` lists its commands.

Stage 2 needs stage 1's `vendor/aeneas` (a Lake path dependency) and binaries. It fetches only
the Mathlib oleans the sources import, then compiles the Aeneas Lean library from source.

The project holds no copy of Keal, it pins a version of it: `keal_version` in `targets.toml`.
`keal` at another version refuses to run here, and CI installs that one, so every run of the
project renders the same gap report. Each Keal version is also written for one toolchain:
`repos.lock`'s `aeneas` and `charon` pins, `lean-toolchain` and the `lake-manifest.json`
packages, copied here at bootstrap. To upgrade, install the new `keal` and set `keal_version`;
`keal` then prints any of those pins that the new version wants changed. Set them, remove the
bumped `vendor/` repos, run `keal setup` and `keal extract`, and commit it all together. The
files `keal bootstrap` wrote here (the lakefile, the CI workflow, the skills) are the project's
from then on.

## Layout

```
repos.lock                 the pinned repos: toolchain + source (shallow checkouts in vendor/)
targets.toml               what is extracted: one Charon + Aeneas run per target; the Keal pin
patches/pre/<repo>/        Rust rewrites, applied by `keal fetch repos`
patches/post/              Lean rewrites of the generated model, applied by `keal extract`
libs/<Lib>/Model/<Target>/ Aeneas output (gitignored) + hand-written *External.lean fills
tests/difftest/            differential tests: a Lean half and a Rust half per test
extractions/               work dir: llbcs, logs, run.json, staged Lean (gitignored)
docs/gap-report.md         the gap inventory (committed; review it in the diff)
.github/workflows/keal.yml CI: installs keal, then extraction, the checks and `lake build`
```

More targets go in `targets.toml` by hand. Target names are Lean module components - CamelCase,
`[A-Z][A-Za-z0-9]*` - so target `Foo`'s model is module `SeatLimit.Model.Foo.Funs`. `keal extract`
enforces that and derives every path from the target name; the library name is the lakefile's
default target.

Each run resets `vendor/` to its pins + `patches/pre/`; a checkout off its pin is an error, a
patch that stops applying fails the run. `keal extract --local` skips the reset, so its
inventory is not for commit.

## Extraction

```sh
keal extract                   # every target
keal extract --only TARGET     # one target
keal extract --local           # vendor/ as is; inventory not for commit
keal extract --dry-run         # list and validate, no toolchain needed
keal gap-report extractions    # re-render the inventory of a finished run
```

A run writes its work files to `extractions/`, copies each usable model into
`libs/SeatLimit/Model/<Target>/`, leaving hand-written files there untouched, and writes the
inventory to `docs/gap-report.md`. A partial or `--local` run's inventory is marked not for
commit; CI checks the committed one against a full run. The pipeline's only edits to generated
code are the post-patches and one linter option, `linter.style.nameCheck`, turned off in
`Types.lean` and `Funs.lean`.

## What a run records

A proof about the model is only as good as the run that produced the model.
So `keal extract` hides nothing. It keeps a complete record of each run in `extractions/`
(gitignored; or the `OUT_DIR` it is given): what ran, on what, with which flags, and how it
ended. Each step can be re-run by hand from the record.

```
extractions/
  run.json                  the run as data: every target, its flags, its exit codes
  charon-<Target>.log       Charon's exact command line, then its output
  aeneas-<Target>.log       Aeneas's exact command line, then its output
  <Target>.llbc             Charon's output, Aeneas's input
  SeatLimit/Model/<Target>/     Aeneas's Lean, post-patched, before the copy into libs/
```

### `run.json`

Written once, after the last target, so a `run.json` always describes a finished run: a run
that dies midway leaves none. Each target appears as resolved, not as written: `[defaults]`
merged in, `*_extra` appended. Open `extractions/run.json` after any run to see one.

| Key | What it records |
| --- | --- |
| `keal` | the Keal version that ran: `targets.toml`'s `keal_version` |
| `features` | the cargo features every target is built with |
| `repo`, `crate` | where Charon ran: `vendor/<repo>/<crate>`, at the `repos.lock` pin |
| `start_from`, `opaque`, `exclude`, `include` | the item lists, after merging |
| `args` | the same lists as the exact Charon flags passed |
| `cargo` | the flags passed through to cargo (`--features ...`) |
| `dest` | where the model is synced in `libs/`, derived from the name |
| `proves` | the theorems the target claims, for the gap report |
| `run` | the exit codes, `charon_rc` and `aeneas_rc`: `0` ok; `1` errors; negative, killed by that signal (`-11` is SIGSEGV, usually a stack overflow); `127`, the tool could not start; `null`, not run (Aeneas runs only if Charon wrote an llbc) |
| `post` | the post-patches applied to the target's Lean, each with its `Gap:` line |
| `pre` | the pre-patches applied to `vendor/` before Charon, each with its `Gap:` line; empty after `--local` |
| `host` | the platform the run was on (`Linux x86_64`): Charon compiled the crate for it |
| `env` | the cargo and rustc variables set in the run's environment (`RUSTFLAGS`, ...), with their values; empty when none was |
| `not_for_commit` | empty for a full run on the pinned source; otherwise why its report must not be committed (`--local run`, `partial run (...)`) |

### The logs

Each log starts with the exact command, working directory included (absolute paths in the
log), then the tool's stdout and stderr as it printed them. Pasted into a shell, the first line
re-runs that step:

```
$ cd vendor/<repo>/<crate> && vendor/charon/bin/charon cargo --preset=aeneas --sysroot=default \
    <args> --dest-file extractions/<Target>.llbc -- --locked <cargo>
$ vendor/aeneas/bin/aeneas -backend lean -split-files -use-lean-modules false -no-progress-bar \
    -print-error-emitters -print-error-diagnostics extractions/<Target>.llbc \
    -dest extractions -subdir SeatLimit/Model/<Target>
```

The fixed flags, and why:

| Flag | Why |
| --- | --- |
| `--preset=aeneas` | Charon's output in the form Aeneas reads |
| `--sysroot=default` | std is not re-translated: it is opaque for every target |
| `-- --locked` | cargo resolves exactly the committed `Cargo.lock`: no silent dependency drift |
| `-split-files` | also writes `*External_Template.lean`: the holes, the trusted surface |
| `-use-lean-modules false`, `-subdir` | plain Lean files, importing each other by their path under `libs/` |
| `-print-error-emitters`, `-print-error-diagnostics` | each error names the part of Aeneas that raised it |

`keal extract --aeneas-args '...'` adds Aeneas flags for debugging; they show on the first line
too. `keal extract` sets, for every tool and every run: `CARGO_INCREMENTAL=0`,
`OCAMLRUNPARAM=b=1` (OCaml backtraces), `~/.cargo/bin` and `~/.elan/bin` first on `PATH`, stdin
from `/dev/null`, and a 64 MB stack (`ulimit -s 65520`), which Charon needs. The rest of the
environment is the shell's.

### What is pinned, what is not

Pinned, each by a file in the repo:

| Input | Pinned by |
| --- | --- |
| Keal | `keal_version` in `targets.toml` |
| the source, Charon, Aeneas | `repos.lock`, by commit |
| the Rust nightly Charon compiles the crate with | `vendor/charon/rust-toolchain`, so by the Charon pin |
| the source's dependencies | its `Cargo.lock` and `cargo --locked` (a pre-patch adds the lockfile when the source tracks none) |
| the cargo features | `targets.toml`: the default ones plus `features` |
| Lean, Mathlib and its dependencies | `lean-toolchain`, `lake-manifest.json` |
| the OCaml packages Aeneas builds with | `OPAM_REPO_SHA` in Keal's `setup.sh`, so by the Keal version |

Not pinned:

- **The platform.** Charon compiles the crate for the machine it runs on, so code selected by
  `cfg` (a 32- or 64-bit backend, SIMD, an OS) follows the host: the model extracted on a laptop
  can differ from CI's. `run.json` records the host, and CI's run is the reference: it fails
  if the committed gap report differs from its own.
- **cargo's environment.** `RUSTFLAGS` and the like, and a `~/.cargo/config.toml`, reach the
  build as they are. `run.json` records the variables, and `keal extract` prints them when any
  is set; it does not see a config file.
- **Mathlib's oleans.** `keal fetch mathlib` downloads them prebuilt from Mathlib's cache
  server, for the pinned commit. Lean loads them as downloaded: they are not rebuilt or
  re-checked here.
- **The prerequisites.** `rustup`, `elan`, `opam`, `make` and the system libraries are whatever
  the machine has.

### What is cleared, what is kept

Before a target runs, its llbc and staged Lean are deleted, so an earlier run's output cannot
pass for this one's; its logs are overwritten. Files of a target no longer in `targets.toml`
(renamed or removed) stay: `run.json` lists exactly what this run ran, so anything it does not
list is from an earlier run.

### From the record to the report

`docs/gap-report.md` is computed from `run.json`, the files on disk and the llbc's own error
flag, never by parsing the logs. Its "Where to look" section names the logs of every target
that is not clean, and `keal gap-report extractions` re-renders it from the record alone. The
report is committed, so a reviewer sees what changed in the diff; CI re-runs a full extraction
and fails if the committed report or `libs/` differ from it, and on a failure uploads
`extractions/` (llbcs aside) as the `extraction-diagnostics` artifact.

## Guardrails

CI (`.github/workflows/keal.yml`) installs `keal`, builds Charon + Aeneas, extracts every target
and runs `lake build`, on every pull request and every push to `main`. Its checks are `keal
check`, which runs the same way locally: `targets.toml`, `libs/` and the gap report against a
fresh extraction, the `native_decide` ban and the difftests. They check that the model is
current, not complete: a blocked target passes with a note; the gap report lists what is missing.

Note for this repository: the workflow above is nested under `languages/keal/verification/`,
so GitHub does not run it — workflows only run from the repository root's
`.github/workflows/`. Until a root-level workflow is added, the gate is manual: run
`keal extract`, `lake build` and `keal check` locally before merging changes here.

## After bootstrap

`keal bootstrap` committed the project and stopped before the Lean build: `keal setup lean`
fetches the Mathlib cache and runs `lake build`. The bootstrap target, `SeatLimit`, is
what `--target` named. From there:

1. Add the items to verify to `targets.toml`, their dependency crates opaque
   (`opaque_extra = ["<crate>::_"]`), and iterate with `keal extract --only`.
2. Close the gaps of each target not `clean` in the gap report with a patch, pre (Rust)
   preferred over post (Lean): the `extract-pre` and `extract-post` skills (`.agent/skills/`).
   `clean` is the tools' verdict. Once `keal setup lean` has fetched Mathlib, `keal extract`
   also runs `lake build` on each synced model: one it rejects (an Aeneas bug) is
   `lean-errors`, a gap too: a post-patch, or `opaque` for a call into Aeneas's library.
3. Replace the template axioms in the `*External.lean` fills with Lean definitions where
   possible (the `extract-post` skill); the rest stay trusted.
4. Write proofs in `libs/SeatLimit/` beside `Model/`, each listed as a `proves` entry of its
   target. A new Mathlib import needs `keal fetch mathlib`.
5. Add difftests in `tests/difftest/`: a fill or the model against the Rust on the same inputs.
6. Run `keal check` before each push.
7. To bump the source: its new commit in `repos.lock`, `rm -rf vendor/formal-methods-playground`, then
   `keal extract`.

#### Bootstrapped by

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/keal-mark-dark.svg">
  <img src=".github/assets/keal-mark.svg" width="40" alt="Keal logo">
</picture>

[Keal](https://github.com/QED-it/keal), formal verification of Rust in Lean 4.
