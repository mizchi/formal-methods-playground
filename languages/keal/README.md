# Keal probe: Rust seat-limit core, proved in Lean 4

[Keal](https://github.com/QED-it/keal) v0.1.0 (QED-it, first released
2026-11) orchestrates Charon (Rust → LLBC) and Aeneas (LLBC → Lean 4)
and wraps them in a verification-project scaffold: pinned source and
toolchain commits, a committed gap report naming everything that did
not translate, pre/post patches for what does not extract, agent
skills for closing gaps, and a recorded audit trail per extraction.

This probe ran it end to end on 2026-12-17, as an agent, on a small
Rust crate written for the purpose.

## Layout

| Path | What |
| --- | --- |
| [`seat-limit/`](seat-limit/) | the Rust crate under verification: `reserve_seat`, `seats_left` |
| [`verification/`](verification/) | the Keal project: pins, targets, gap report, spec, proofs |

The domain is the sequential core of
[`usecases/write-skew-seat-limit/`](../../usecases/write-skew-seat-limit/):
the TLA+ model there proves the *protocol* never overfills a 1-seat
plan; this probe proves the single-threaded admission decision an
implementation runs inside the lock. Same problem shape, other half.

## Property verified

For **every** `u32` input pair, about the extracted Lean model of the
Rust (not a hand-written model):

- `reserve_seat` never panics — in particular no overflow at
  `members = seats = u32::MAX`;
- `Some n` implies `n = members + 1 ∧ n ≤ seats` (admission only
  into a free seat);
- `None` implies `seats ≤ members` (refusal only when full);
- `seats_left` equals the spec's truncated difference
  `seats - members`.

Theorems: `SeatLimit.Proof.reserve_seat_spec`,
`SeatLimit.Proof.seats_left_spec` in
[`verification/libs/SeatLimit/Proof/SeatLimit.lean`](verification/libs/SeatLimit/Proof/SeatLimit.lean).
`seats_left_spec` is stated against the independent spec definition
`Spec.seatsLeft` in
[`verification/libs/SeatLimit/Spec/Admission.lean`](verification/libs/SeatLimit/Spec/Admission.lean);
`reserve_seat_spec` states its postcondition inline (the same
admission rule as `Spec.reserveSeat`, but the theorem does not
reference that definition, so editing the spec alone would not
break it). Both proofs are a few lines (`rw` + Aeneas `step*`, one
`simp_all`).

## Result (2026-12-17, this machine)

```
$ keal extract
    clean: 2 Lean file(s)
    synced to libs/SeatLimit/Model/SeatLimit: Types.lean, Funs.lean
    lake build: ok
==> report written to docs/gap-report.md: 1 target(s), 0 axiom(s), 0/0 gap(s) filled, 0 hard blocker(s)

$ lake build
info: ... 'SeatLimit.Proof.reserve_seat_spec' depends on axioms: [propext, Classical.choice, Quot.sound]
info: ... 'SeatLimit.Proof.seats_left_spec' depends on axioms: [propext, Classical.choice, Quot.sound]
Build completed successfully (1808 jobs).

$ keal check
==> targets
==> extraction
==> native-decide
==> difftest
no tests under tests/difftest
all checks passed
```

Gap report verdict `clean`: Charon ok, Aeneas ok, **0 sorry,
0 axioms, 0 gaps** — the whole crate is inside Aeneas's supported
subset, so no fills, no patches, no trusted axioms beyond Lean's own.
The extracted model is a near-literal transcription:

```lean
def reserve_seat (members : Std.U32) (seats : Std.U32) : Result (Option Std.U32) := do
  if members < seats
  then let i ← members + 1#u32
       ok (some i)
  else ok none
```

## Commands

Prerequisites: Python ≥ 3.11, `rustup`, `elan`, `opam` 2.5+, GNU
make, and (Linux) the `libgmp-dev` system package. Then:

```sh
uv tool install 'git+https://github.com/QED-it/keal.git@v0.1.0'   # or pipx
opam init --bare --disable-sandboxing -y   # keal does not do this for you
cd languages/keal/verification
keal setup        # toolchain (Charon + Aeneas from pins), Mathlib cache, extract, lake build
keal extract      # after changing the crate pin, targets.toml, or a patch
lake build        # the proofs — keal check does NOT run this
keal check        # targets parse, libs/ + gap report as committed, no native_decide, difftests
```

Pass looks like the output above. Fail looks like: a non-`clean`
verdict row in `docs/gap-report.md`, `sorry`/axiom counts above zero,
or `lake build` errors naming the unsolved goal.

Note the source pin: `verification/repos.lock` pins this repository
at the commit that added `seat-limit/`. Changing the crate means
committing it, updating the pin, and re-running `keal extract` — the
model is re-derived, and a proof that no longer holds fails
`lake build`. That is the intended workflow, and the friction of it
(see below) is part of the probe.

## Breaking variant (negative control, run 2026-12-17)

Weaken the guard: `members < seats` → `members <= seats` in
`reserve_seat`. Applied as a Keal pre-patch
(`patches/pre/formal-methods-playground/99-break-guard.patch`, not
committed) so the pinned source itself stayed untouched:

- `keal extract` still succeeds; gap report verdict stays **`clean`**,
  0 sorry, 0 axioms. The gap report measures translation coverage,
  not correctness — by design, but worth seeing once.
- `lake build` fails on the proof, with the two goals that matter:

```
error: libs/SeatLimit/Proof/SeatLimit.lean:23:45: unsolved goals
case hmax
h✝ : members ≤ seats
⊢ ↑members + ↑1#u32 ≤ U32.max

h✝ : members ≤ seats
i_post : ↑i = ↑members + 1
⊢ ↑i = ↑members + 1 ∧ ↑i ≤ ↑seats
```

  i.e. both the overflow side condition (at `members = u32::MAX`) and
  the seat bound are unprovable, exactly the two ways the weakened
  guard is wrong. Removing the patch and re-extracting restored
  `clean` + green build + green `keal check`.

## Setup cost

Measured on a throttled VM (1.5 CPU), so wall times are inflated;
treat them as an upper bound, disk as exact.

| Stage | Wall | Disk |
| --- | --- | --- |
| install uv/rustup/elan/opam/keal | ~1 min | — |
| opam switch: OCaml 5.3.0 + Aeneas deps (~130 pkgs) | ~30 min | `~/.opam` 2.7 GB (shared across projects) |
| `keal bootstrap` toolchain build (Charon nightly Rust + Aeneas OCaml) | 28m44s | `vendor/` 1.5 GB |
| `keal setup lean` (Mathlib cache 1476 files + Aeneas Lean lib) | ~27 min over two runs | `.lake/` 1.7 GB |
| warm `keal extract` | 5–9 s | |
| warm `lake build` / `keal check` | ~6 s / 0.2 s | |

Plus `~/.rustup` 3.0 GB (stable + Charon's pinned nightly) and
`~/.elan` 3.0 GB (Lean v4.35.0). First project on a machine is a
multi-GB, multi-toolchain commitment; subsequent ones share the opam
switch and toolchains but still carry their own `vendor/` + `.lake/`.

## Friction found

1. **`opam init` is on you.** `keal bootstrap` fails with
   `Opam has not been initialised` (exit 50) on a fresh machine; its
   own CI does the init, the local setup path does not.
2. **System packages leak in.** Aeneas deps need `libgmp-dev`;
   keal's `opam install --confirm-level=unsafe-yes` tries to install
   it via the system package manager and failed here (empty apt
   lists). Workaround used: extract the `.deb` under `~/.local` and
   point `C_INCLUDE_PATH`/`LIBRARY_PATH`/`PKG_CONFIG_PATH` at it,
   pre-installing the deps with `--no-depexts`. On a normal dev
   machine this is one `apt`/`brew` install, but it is not the
   hermetic story the pinning suggests.
3. **A verification project wants to be its own repo.** Bootstrap
   requires an empty directory outside any git repo and pins the
   source by URL + commit. Vendoring into this playground meant
   bootstrapping in scratch against a `file://` URL, copying the
   project in, and rewriting the pin to the GitHub URL — fetchable
   only once the branch is pushed. The generated
   `.github/workflows/keal.yml` is inert in a subdirectory, so the
   "CI rechecks on every push" story needs a root-level workflow
   written by hand here.
4. **`keal check` is shallower than it sounds.** It validates
   `targets.toml`, checks `libs/` + gap report are as committed
   (git cleanliness), bans `native_decide`, and runs difftests —
   0.2 s, no extraction, no `lake build`. The real gate is CI
   (extract + build + check) or running those yourself. A green
   local `keal check` alone proves nothing about the theorems.
5. **Difftests assume the crate is the repo root.** `ci_checks.py`
   seeds `tests/difftest/Cargo.lock` from `vendor/<repo>/Cargo.lock`;
   with the crate in a subdirectory (`--crate languages/keal/seat-limit`)
   that path does not exist, so adding a difftest would break the
   check. Untested beyond reading the code — no difftest was needed
   here (no axioms to cross-check).
6. **Version rigidity.** A keal version is written for exactly one
   Charon/Aeneas/Lean/Mathlib pin set and refuses projects pinned
   otherwise. Good for reproducibility, but upgrades are a flag day
   across every project.

None of these blocked the probe; 1–3 cost real time, 4–5 are the
kind of thing to know before trusting a green check.

## Trusted surface

- Charon and Aeneas: the model is their translation of the Rust;
  nothing here re-checks the translation itself.
- Aeneas's Lean library: semantics of `U32` arithmetic and the
  `Result`/`⦃ ⦄` postcondition machinery.
- `Spec/Admission.lean`: hand-written, read against the intended
  admission rule, not derived from anything.
- Platform `cfg` selection is not pinned (recorded in
  `extractions/run.json`); this crate has no `cfg`, so it does not
  bite here.
- No fills, no axioms, no `native_decide`: `#print axioms` lists
  only `propext`, `Classical.choice`, `Quot.sound`.

## Comparison with the existing probes

- **vs `languages/lean/Rbac.lean`** (direct Lean): there the model is
  hand-written Lean and the theorem is about that model; the link to
  any implementation is by eyeball. Here the model is machine-derived
  from the Rust that ships, and re-derived on every pin bump — the
  drift problem is engineered away, at the cost of the toolchain.
- **vs Dafny / F\*** (`checkout_form.dfy`, `CheckoutForm.fst`): those
  verify a program written in the verifier's own language and
  generate code from it. Keal verifies Rust that already exists, in
  place. If the implementation language is negotiable, Dafny's
  single-tool story is far cheaper; if the Rust is the asset, Keal is
  the only probe here that touches it.
- **vs TLA+ seat-limit usecase**: complementary, not competing.
  Protocol properties (write skew under isolation levels) stay with
  the model checker; the sequential core's arithmetic/overflow
  correctness is what extraction + Lean buys.
- **vs `usecases/test-oracle/lean-rust`**: that uses a Lean model as
  a test oracle for Rust — sampling. This is the universal version
  of the same instinct, with the model generated instead of mirrored.

## Verdict

Keal earns its place in the playground, with eyes open. The core
idea — pinned extraction, named gaps, no silent sorry/axiom,
recorded runs — worked exactly as advertised on the first real
target, and the negative control shows the discrimination is real:
coverage stays green, the theorem catches the bug, and the failing
goals name the two ways it is wrong. The proof burden for
Aeneas-subset Rust was near zero (`step*`).

The cost is operational, not intellectual: three language toolchains
(Rust nightly, OCaml, Lean) plus Mathlib, system-package leakage,
own-repo assumptions, and a local check that is weaker than its
name. For a crate that matters and changes — where "the model
drifted from the code" is the failure mode you fear — that trade
looks right. For a one-off property check, Dafny or direct Lean
remains the cheaper tool. Next probe if this continues: a target
that actually hits a gap (iterator-heavy or `std`-touching code), to
exercise the patch methodology and agent skills, which this clean
crate never touched.
