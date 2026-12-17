---
name: extract-post
description: >-
  Write a post-extraction Lean patch in patches/post/ that replays the Rust call Aeneas
  failed to emit, or fill a committed FunsExternal / TypesExternal boundary. Use when
  extract-pre stops as too strong, or for a gap already classified as Lean-side.
disable-model-invocation: true
---

# Post-extraction

Replay the Rust call in the extracted Lean. This is the fallback side: an unclassified gap
starts at [extract-pre](../extract-pre/SKILL.md), whose scope, done criteria and Forbid
list hold here too.

Commands: [commands.md](commands.md).

Classes:

- `replay`: the body is the Rust call Aeneas failed to emit, literals and ops matching.
- `boundary`: identified with a trusted interface, once per boundary, not per wrapper.
- `totality`: panic / `Result` / `Option` channel changed, paths recorded. Example: a
  `&mut self` check-then-update is `(Result Unit E) × State` in Aeneas. A body that fails
  with `fail assertionFailure` or `Option` instead is `totality`. Dropping the check is
  `weaken`: refuse.
- `hand-model`: the body is the spec or a new implementation. Only with the user's approval
  in this session.

## Loop

1. Confirm the operational spec from the Rust: inputs, success, failure.
2. Take the control copy. Then either replay the Rust call in
   `extractions/<Lib>/Model/<Target>/`, or, if this symbol is the designated boundary,
   fill the committed `FunsExternal` / `TypesExternal` under `libs/` by hand (no patch;
   [known fills](commands.md#known-fills)).
3. Write `patches/post/<name>.patch`, heading then diff. `--dry-run`, then re-extract
   `--only`.
4. In `docs/gap-report.md`: section 5 lists the patch under `post`, not as
   **not applied**. The target's `Post-patches` count includes it and its `sorry` count is
   down by what the patch filled.
5. [Typecheck](commands.md#typecheck). A `sorry` count, a diff or a clean Aeneas log is
   not one.

## Too strong - refuse

1. The body is a hand-written spec function, without `hand-model` approval.
2. A guard is dropped or an error swallowed.
3. A new `axiom` appears in generated `Funs.lean`.
4. Templates are patched when `FunsExternal` / `TypesExternal` is the hole.

## Evidence

The typecheck shows the body elaborates, `#print axioms` what it rests on. Neither shows it
is the Rust call. The machine checks only that the patch applies to each target on its
`Targets:` line. The rest is on the author: read the Rust call and record its literals,
operations, order and error paths in the heading. A body whose observable cannot be stated
is a `hand-model`.

## Heading

A keyed block above the diff, the record a reviewer reads instead of the chat:

```
Gap: <the function as the Aeneas log names it, else the Lean def(s) lake build rejects>
Targets: <the targets it applies to, comma-separated>
Error: <Aeneas/Charon failure, with the mismatch if there is one>
Why not the other side: <the Rust tries and why they were too strong>
Tests: <the CI checks that bind the Lean, and whether `lake build` compiles it>
Upstreamable: yes | no
Axioms: unchanged | <what>
```

- `Gap:` is copied, never retyped ([commands.md](commands.md#gap-name)).
- `Targets:` is read by `keal extract`, which applies the patch to each.
- `Error` and `Why not the other side` may wrap lines: the type mismatch, the `const` /
  `static` tries. No slogans. `Why not the other side` is what justifies leaving pre.
- `Tests:` says whether `lake build` reaches the patched Lean. A target that syncs
  (`clean`, `tool-errors` or `lean-errors`) is compiled by CI. A `sorry` target is never
  synced, so its Lean elaborates only by hand. `cargo test` cannot pass or fail on a Lean edit.
- `Axioms:` matches `#print axioms`.

A heading that outgrows a short block: stop and ask before moving it to a file of its own.

## Forbid

Plus extract-pre's list.

- Editing generated files under `libs/` (`Types`, `Funs`, the `*External_Template`s): the
  next sync overwrites them. Edit `extractions/<Lib>/Model/<Target>/`.
- Capturing `TypesExternal.lean` / `FunsExternal.lean` as a post-patch: they are not
  generated.
