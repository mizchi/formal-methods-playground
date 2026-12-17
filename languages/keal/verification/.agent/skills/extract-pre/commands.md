# Commands

## Find the function

Extract names are mangled, and the hand-written specs are no index.

1. Start from the Rust item or the log, `extractions/{charon,aeneas}-<Target>.log`:
   `Could not translate ...::name`, plus the `Source:` span.
2. Grep `extractions/<Lib>/Model/<Target>/{Funs,Types}.lean` for the Rust method name or
   the `Source: '.../<file>.rs', lines N` comment. The last Lean path component is usually
   the Rust method name.

Traps:

- Aeneas emits either a named `sorry` def or only a bare `sorry` in the trait-impl
  structure. No named def still means that Rust item: the log span is the join.
- `FunsExternal_Template` names opaque callees (the dependency's function), not the
  crate's wrapper. Those are not the function under repair.

## Try a strategy

Every `keal extract` run resets `vendor/` to its pin plus the committed pre-patches
(`keal fetch repos`). `--local` skips that, so the edit survives.

```sh
keal extract --only <Target> --local
(cd vendor/<repo>/<crate> && cargo test --locked)
```

## Write the patch

Copy each file aside before editing it. `keal fetch repos` has already applied the committed
pre-patches, so the diff holds only the new delta. `-L` labels the sides for
`git apply -p1` in `vendor/<repo>`, how `keal fetch repos` applies it. Several files: one
diff each, appended.

```sh
R=vendor/<repo>; F=src/<file>.rs   # F relative to the repo
mkdir -p extractions/.control/$(dirname $F) && cp $R/$F extractions/.control/$F
# edit $R/$F, write the heading to $P, then append the diff
P=patches/pre/<repo>/<name>.patch
diff -u -L a/$F -L b/$F extractions/.control/$F $R/$F >> $P
keal extract --dry-run         # no toolchain: layout, `Gap:` lines
keal extract --only <Target>   # keal fetch repos applies the patch
```

Patch names: `[a-z0-9][a-z0-9._-]*`, applied in sorted order, so a new one sorts after any
it builds on. A pre-patch applies all-or-nothing: one broken by upstream drift fails the
run.
