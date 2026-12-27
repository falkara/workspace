/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.Data.Int.NthRoot.Defs
public import Mathlib.Data.Rat.Floor
import Falkara.Linter
import Mathlib.Analysis.SpecialFunctions.Pow.NthRootLemmas

/-!
# Root

The module defines the root of a rational number rounded down to a number of decimal places, which
Mathlib states for the natural numbers alone, and proves that it lies below the root by less than a
unit of the last place.

## Implementation Notes

The root of a rational number is irrational in general, so the module takes the floor of the root
of the number scaled by a power of 10, which is the floor of the scaled root.
-/

@[expose] public section

namespace Rat

/-- The root of a rational number of a degree, rounded down to a number of decimal places, 0 for a
rational number below 0, and 0 at a degree that is not positive.

{name}`Nat.nthRoot` -/
@[nolint sourced] -- A candidate for a contribution to Mathlib.
def nthRoot (n places : ℤ) (q : ℚ) : ℚ :=
  if 0 < n then (Int.nthRoot n.toNat ⌊q * 10 ^ (n * places)⌋ : ℚ) / 10 ^ places else 0

variable {n : ℕ} {q : ℚ}

/-- The root at a degree that is not 0 is the root of a natural number, scaled back. -/
theorem nthRoot_natCast (hn : n ≠ 0) (places : ℤ) (q : ℚ) :
    nthRoot n places q =
      (Nat.nthRoot n ⌊q * (10 ^ places) ^ n⌋.toNat : ℚ) / 10 ^ places := by
  have positive : (0 : ℤ) < n := by exact_mod_cast Nat.pos_of_ne_zero hn
  rw [nthRoot, ite_eq_left positive, mul_comm (n : ℤ), zpow_mul, zpow_natCast]
  simp [Int.nthRoot]

/-- The power of the root is at most the rational number. -/
theorem nthRoot_pow_le (hn : n ≠ 0) (places : ℤ) (hq : 0 ≤ q) :
    nthRoot n places q ^ n ≤ q := by
  have scale : (0 : ℚ) < (10 ^ places) ^ n := pow_pos (zpow_pos (by norm_num) places) n
  rw [nthRoot_natCast hn, div_pow, div_le_iff₀ scale]
  have bound : Nat.nthRoot n ⌊q * (10 ^ places) ^ n⌋.toNat ^ n ≤ ⌊q * (10 ^ places) ^ n⌋.toNat :=
    Nat.pow_nthRoot_le_iff.mpr (Or.inl hn)
  calc ((Nat.nthRoot n ⌊q * (10 ^ places) ^ n⌋.toNat : ℚ)) ^ n
      ≤ (⌊q * (10 ^ places) ^ n⌋.toNat : ℚ) := by exact_mod_cast bound
    _ = (⌊q * (10 ^ places) ^ n⌋ : ℚ) := by
      exact_mod_cast Int.toNat_of_nonneg (Int.floor_nonneg.mpr (mul_nonneg hq scale.le))
    _ ≤ q * (10 ^ places) ^ n := Int.floor_le _

/-- The power of the root and a unit of the last place is greater than the rational number. -/
theorem lt_nthRoot_add_pow (hn : n ≠ 0) (places : ℤ) (q : ℚ) :
    q < (nthRoot n places q + 1 / 10 ^ places) ^ n := by
  have scale : (0 : ℚ) < (10 ^ places) ^ n := pow_pos (zpow_pos (by norm_num) places) n
  rw [nthRoot_natCast hn, ← add_div, div_pow, lt_div_iff₀ scale]
  have bound := Nat.lt_pow_nthRoot_add_one hn ⌊q * (10 ^ places) ^ n⌋.toNat
  calc q * (10 ^ places) ^ n < ⌊q * (10 ^ places) ^ n⌋ + 1 := Int.lt_floor_add_one _
    _ ≤ (⌊q * (10 ^ places) ^ n⌋.toNat : ℚ) + 1 := by
      gcongr
      exact_mod_cast Int.self_le_toNat _
    _ ≤ ((Nat.nthRoot n ⌊q * (10 ^ places) ^ n⌋.toNat : ℚ) + 1) ^ n := by exact_mod_cast bound

end Rat
