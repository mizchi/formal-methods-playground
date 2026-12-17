# Commands

`keal extract --only <Target>` stages the editable tree
`extractions/<Lib>/Model/<Target>/`: what post-patches apply to (`git apply -p1` there) and
what gets scanned and synced. Logs: `extractions/{charon,aeneas}-<Target>.log`.

## Control

`keal extract` applies post-patches in place, so the unpatched Aeneas output is gone after a
re-run. Copy it before any patch, pre or post: it is the base of the post diff and of "no
new diagnostic". `extractions/` is gitignored.

```sh
L=<Lib> T=<Target>
keal extract --only $T
mkdir -p extractions/.control && cp -r extractions/$L/Model/$T extractions/.control/$T
```

## Gap name

`Gap:` is the name in the Aeneas `... '<name>' because of previous error` line, copied
exactly, so the report's patch list greps back to the log. Not the `[crate::...::name]` of
the `Source:` comment, not the `Name pattern:` line. Nothing checks it: a near-miss is
silent.

```sh
grep "because of previous error" extractions/aeneas-$T.log
```

No such line when Aeneas emitted the body and `lake build` rejects it (an Aeneas bug, the
target `lean-errors`): `Gap:` is then the generated Lean `def` names the errors are in,
comma-separated. A rejected `lift (f ...)`, `f` in Aeneas's library, takes no patch: Charon
translated `f`, so Aeneas took it as infallible. Make it opaque in `targets.toml`, as the
template does `RangeInclusive::new`.

## Write the patch

Generated files only, none added, removed or renamed. One diff per file, appended after the
heading. Names and order as for pre
([../extract-pre/commands.md](../extract-pre/commands.md#write-the-patch)).

```sh
P=patches/post/<name>.patch
diff -u -L a/Funs.lean -L b/Funs.lean \
  extractions/.control/$T/Funs.lean extractions/$L/Model/$T/Funs.lean >> $P
keal extract --dry-run   # no toolchain: also post `Targets:`
keal extract --only $T
```

A post-patch that does not apply aborts the run: our own breakage, not a translation gap.

## Typecheck

Required after either side. `lake build` sees `libs/` only, and a `sorry` target is never
synced there, so until the target syncs, typecheck the staging tree directly. `lean -o`
accepts only files under the repo root: stage under the gitignored `extractions/.typecheck/`.
The `*External_Template.lean` files are the axiomatized boundary: rename them, do not fill
them.

```sh
TC=extractions/.typecheck; L=<Lib> T=<Target>; S=extractions/$L/Model/$T; M=$L/Model/$T
rm -rf $TC; mkdir -p $TC/$M $TC/out/$M
cp $S/Funs.lean $S/Types.lean $TC/$M/
cp $S/TypesExternal_Template.lean $TC/$M/TypesExternal.lean
cp $S/FunsExternal_Template.lean  $TC/$M/FunsExternal.lean
# Scratch oleans first, and plain `lean`: `lake env` would put .lake/build's $L.Model.$T.* ahead.
export LEAN_PATH="$PWD/$TC/out:$(lake env printenv LEAN_PATH)"
for m in TypesExternal Types FunsExternal Funs; do
  lean -o $TC/out/$M/$m.olean $TC/$M/$m.lean || echo "FAILED $m"
done
```

Read it as:

- `declaration uses 'sorry'` at the function: the patch did not take.
- An error at the function: the body is wrong. Fix it, do not capture it.
- Errors elsewhere: re-run with `S=extractions/.control/$T` and diff. Only a diagnostic new
  against the control counts.

Known in some `sorry` targets: Aeneas emits unfilled trait-impl fields as bare `sorry`
structure entries (`{ sorry sorry field := ... }`). That is a parse error, not a `sorry`
warning, and it hides everything below it. Typecheck a copy truncated above the trait impl.

Then show the body is real, not just parseable: append to the checked `Funs.lean` (or the
truncated copy) and run `lean` on it with the `LEAN_PATH` above.

```lean
#check @<full def name>
#print axioms <full def name>
```

`#check` shows the Aeneas signature. `#print axioms` lists no `sorryAx`, and what it lists
is the heading's `Axioms:` line.

## Known fills

The template `targets.toml` makes some `core` functions opaque. Their fills, `core`'s bodies,
with a `step` lemma for unsigned indices after the `contains`, are in
[known-fills.lean](known-fills.lean): `keal extract` writes them into a new `FunsExternal.lean`
in place of their axioms. Copy them by hand into a fill seeded before. `RangeInclusive::new`,
opaque there too, needs none: Aeneas's library defines it.

