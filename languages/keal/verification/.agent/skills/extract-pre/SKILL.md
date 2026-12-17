---
name: extract-pre
description: >-
  Close one extraction gap, a Rust function Charon/Aeneas did not translate, with a
  pre-extraction Rust patch in patches/pre/, the preferred side. Use when a generated
  Lean def is sorry or an Aeneas/Charon log names a dropped function. Falls back to
  extract-post when the rewrite is too strong.
disable-model-invocation: true
---

# Pre-extraction

Edit vendor Rust so the next extract emits a body. One function per run, or one cluster
that shares a single Aeneas/Charon error. Done when the function has a Lean body that
typechecks, the rest of the target is no worse, and the patch heading records why the
patch exists.

The extract models the Rust. The hand-written specs are not a source of bodies.

The rewrite is the same ops on all inputs (`equiv-rewrite`), or a documented `totality`
change: panic / `Result` / `Option` channel, paths recorded. A dropped or extra guard
(`weaken` / `strengthen`) is refused.

Commands: [commands.md](commands.md). Control copy and typecheck:
[../extract-post/commands.md](../extract-post/commands.md).

## Loop

1. Join the Rust, the Aeneas/Charon log and the generated `sorry`
   ([commands.md](commands.md#find-the-function)). Do not open the hand-written specs.
2. Write the operational spec from the Rust: inputs, success (state + return), failure
   (error, state unchanged?). Classify the failure: language feature, opaque-boundary
   typing, toolchain crash, or algorithm outside the subset.
3. Try a `targets.toml` cut first (`start_from`, `opaque`, `exclude`, `include`,
   `*_extra`), no patch.
4. Take the Lean control copy. Then at most three distinct strategies, not three tweaks of
   one, each extracted `--only <Target> --local`.
5. Tests: [Evidence](#evidence).
6. Write `patches/pre/<repo>/<name>.patch`, heading then diff. `--dry-run`, then
   re-extract `--only` without `--local`.
7. In `docs/gap-report.md`: verdict no worse, nothing went `no-lean`, the `sorry` count
   down or the function's template axiom gone from section 3, the patch listed as `pre` in
   section 5. The report has no per-function list: grep the generated Lean for the body.
8. Typecheck. A `sorry` count, a diff or a clean Aeneas log is not one.

## Too strong - go to extract-post

Zero strategies when the function belongs to an opaque dependency, or the error is
"cannot type this opaque call" on a thin wrapper. Exception: a literal argument (a `b"..."`
passed as `&'static [u8]`) becomes a `const` of the same bytes, which Aeneas translates.

Stop after the current try when the rewrite:

1. Changes observable output: bytes written, their order, lengths.
2. Changes which inputs succeed vs error. Exception: a panic its callers already treat
   as fatal becoming a documented `Result`.
3. Changes a public signature of an in-scope item.
4. Reimplements an opaque dependency in-crate.
5. Is longer than the original and not a mechanical subset rewrite, or needs call-site
   edits in other modules. Exception: [shared helper](#shared-helper).
6. Drops an upstream test or changes what one checks.
7. Is "a different function Aeneas will like".

A good pre-patch is an in-crate equivalent, unblocks many functions, or is upstreamable.

### Shared helper

Rule 5 is about semantic reach, not line count. A non-trivial rewrite at three or more
call sites becomes one `pub(crate)` helper with its own tests plus N call-site
substitutions: one function to review, one target for the mutation check. A trivial one
stays inline: four `.cloned()` sites need no helper.

A helper used by several patches lives in `patches/pre/<repo>/00-shared-helpers.patch`
with its tests. Patches call it, never re-add it. A boundary helper goes in
`[defaults].opaque`, since pre-patches apply repo-wide. The series applies in order, so a
later patch's context includes earlier patches' lines: helpers go at the end of the file
and of its test module.

## Evidence

`cargo test --locked` catches regressions. It does not show the rewrite equals the
original: nothing in the suite was chosen to tell them apart. Green is necessary, not
sufficient. A pre-existing failure is listed in the heading with its reason, only when
there is no other path. The same patch ships:

1. A test that calls the rewritten item directly, covering every branch, with at least one
   success and one failure case.
2. The mutation check: break the rewrite (flip a comparison, drop a branch, change a
   constant) and confirm the new tests fail. The heading records the mutation and what
   caught it.

An item with no branches and no failure mode says so in the heading instead of a
manufactured negative case.

## Heading

`Gap:`, one line that completes "`<patch>` fixes ..." in the gap report's inventory, then
prose. No other key. The prose is the record a reviewer reads instead of the chat: the
failure, the strategies and why they failed, the rewrite, why it is the same ops, the tests
and the mutation. Facts, not narration.

Example: reachable `.cloned()` makes Aeneas die on `Iterator` clauses, and `.map(|x| *x)`
is the same on `Copy` items. A few call sites, no API change, upstreamable. The heading
names the Aeneas bug, the alternatives and why they fail, the sites (test-only ones are out
of graph). No branches and no failure mode, so no negative case. The mutation
`.map(|x| x.clone())` on a non-`Copy` item does not compile. "cloned broke Aeneas" is not a
heading.

## Forbid

Also binding on extract-post.

- Patching opaque dependency crates.
- Extracting every target while iterating.
- One patch hiding several judgments.
- Excluding the function to get a green verdict.
- Iterating on a tens-of-MB llbc: one attempt, then report.
- Editing `libs/` or generated Lean here: that is extract-post.
