-- `core`'s bodies for the functions the template `targets.toml` makes opaque, a `step` lemma
-- for unsigned indices after some. `keal extract` writes them into a new `FunsExternal.lean`
-- in place of their axioms. One fill per paragraph: no blank line inside one.

@[rust_fun "core::ops::range::{core::ops::range::Range<@Idx>}::contains"]
def core.ops.range.Range.contains {Idx U : Type _} (_ : core.cmp.PartialOrd Idx Idx)
    (ordIU : core.cmp.PartialOrd Idx U) (ordUI : core.cmp.PartialOrd U Idx)
    (self : core.ops.range.Range Idx) (item : U) : Result Bool := do
  let lo ← ordIU.le self.start item
  if !lo then ok false else ordUI.lt item self.«end»
open Aeneas.Std.ScalarElab in
uscalar @[step] theorem core.ops.range.Range.contains'S_spec (r : core.ops.range.Range «%S»)
    (x : «%S») :
    core.ops.range.Range.contains core.cmp.PartialOrd'S core.cmp.PartialOrd'S
      core.cmp.PartialOrd'S r x
    ⦃ b => b = decide (r.start.val ≤ x.val ∧ x.val < r.«end».val) ⦄ := by
  simp [core.ops.range.Range.contains, liftFun2, core.cmp.impls.PartialOrd'S.le,
    core.cmp.impls.PartialOrd'S.lt]
  split <;> simp_all [WP.spec_ok]

@[rust_fun "core::ops::range::{core::ops::range::RangeInclusive<@Idx>}::contains"]
def core.ops.range.RangeInclusive.contains {Idx U : Type _} (_ : core.cmp.PartialOrd Idx Idx)
    (ordIU : core.cmp.PartialOrd Idx U) (ordUI : core.cmp.PartialOrd U Idx)
    (self : core.ops.range.RangeInclusive Idx) (item : U) : Result Bool := do
  let lo ← ordIU.le self.start item
  if !lo then ok false else if self.exhausted then ordUI.lt item self.«end»
  else ordUI.le item self.«end»
open Aeneas.Std.ScalarElab in
uscalar @[step] theorem core.ops.range.RangeInclusive.contains'S_spec
    (r : core.ops.range.RangeInclusive «%S») (x : «%S») (h : r.exhausted = false) :
    core.ops.range.RangeInclusive.contains core.cmp.PartialOrd'S core.cmp.PartialOrd'S
      core.cmp.PartialOrd'S r x
    ⦃ b => b = decide (r.start.val ≤ x.val ∧ x.val ≤ r.«end».val) ⦄ := by
  simp [core.ops.range.RangeInclusive.contains, h, liftFun2, core.cmp.impls.PartialOrd'S.le]
  split <;> simp_all [WP.spec_ok]

@[trait_default, rust_fun "core::ops::range::RangeBounds::contains"]
def core.ops.range.RangeBounds.contains.default {Self T U : Type _}
    (rb : core.ops.range.RangeBounds Self T) (ordTU : core.cmp.PartialOrd T U)
    (ordUT : core.cmp.PartialOrd U T) (self : Self) (item : U) : Result Bool := do
  let s ← rb.start_bound self
  let lo ← (match s with
    | .Included a => ordTU.le a item
    | .Excluded a => ordTU.lt a item
    | .Unbounded => ok true : Result Bool)
  if !lo then ok false else
  let e ← rb.end_bound self
  match e with
    | .Included b => ordUT.le item b
    | .Excluded b => ordUT.lt item b
    | .Unbounded => ok true

@[trait_default, rust_fun "core::ops::range::RangeBounds::is_empty"]
def core.ops.range.RangeBounds.is_empty.default {Self T : Type _}
    (rb : core.ops.range.RangeBounds Self T) (ord : core.cmp.PartialOrd T T) (self : Self) :
    Result Bool := do
  let s ← rb.start_bound self
  let e ← rb.end_bound self
  let nonEmpty ← (match s, e with
    | .Unbounded, _ => ok true
    | _, .Unbounded => ok true
    | .Included a, .Included b => ord.le a b
    | .Included a, .Excluded b | .Excluded a, .Included b | .Excluded a, .Excluded b =>
      ord.lt a b : Result Bool)
  ok (!nonEmpty)
