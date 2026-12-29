/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Algebra.Group.Monoid
public import Mathlib.Data.Rat.Init
public import Mathlib.Tactic.ToDual

import Mathlib.Tactic.SplitIfs

/-!
# Transfer

The module defines a sample library of transfers of money between accounts, whose functions take and
give a value of every kind that crosses into C: a structure, a structure of a single field, a type
of several constructors, one whose constructors hold no field, a list, an optional value, a pair, a
number of every kind, a boolean, and a string. It defines functions that do not cross as well, which
the checks of the compiled packages have refused.
-/

@[expose] public section

namespace Fixture.Transfer

/-- A currency. -/
inductive Currency where
  /-- The crown. -/
  | crown
  /-- The euro. -/
  | euro
  deriving DecidableEq

/-- An account with its balance. -/
structure Account where
  /-- The identifier of the account. -/
  id : String
  /-- The money on the account. -/
  balance : Nat
  /-- The currency of the money. -/
  currency : Currency
  /-- Whether the account is closed. -/
  closed : Bool

/-- A limit, which holds a single field, so Lean stores it as that field. -/
structure Limit where
  /-- The most money of one transfer. -/
  amount : Nat

/-- A reason to refuse a transfer. -/
inductive Refusal where
  /-- The transfer moves no money. -/
  | nothingToMove
  /-- An account is closed. -/
  | closed (id : String)
  /-- The source holds less than the amount. -/
  | insufficientFunds (balance missing : Nat)
  /-- The accounts hold money of two currencies. -/
  | currencies (source target : Currency)

/-- A decision on a transfer. -/
inductive Decision where
  /-- The transfer is refused. -/
  | refused (reason : Refusal)
  /-- The transfer is accepted, with both accounts as they stand after it. -/
  | accepted (source target : Account)

/-- Decides on a transfer. -/
def decide (source target : Account) (amount : Nat) : Decision :=
  if amount = 0 then .refused .nothingToMove
  else if source.closed then .refused (.closed source.id)
  else if target.closed then .refused (.closed target.id)
  else if source.currency ≠ target.currency then
    .refused (.currencies source.currency target.currency)
  else if source.balance < amount then
    .refused (.insufficientFunds source.balance (amount - source.balance))
  else .accepted { source with balance := source.balance - amount }
    { target with balance := target.balance + amount }

/-- Gives the first account of an identifier, where one of the accounts has it. -/
def find (accounts : List Account) (id : String) : Option Account :=
  accounts.find? (·.id == id)

/-- Gives the accounts whose balance is within a limit and the money on the others. -/
def split (accounts : List Account) (limit : Limit) : List Account × Nat :=
  (accounts.filter (·.balance ≤ limit.amount),
    ((accounts.filter (limit.amount < ·.balance)).map (·.balance)).sum)

/-- Gives twice a limit. -/
def double (limit : Limit) : Limit :=
  { amount := 2 * limit.amount }

/-- Gives the other currency. -/
def exchange : Currency → Currency
  | .crown => .euro
  | .euro => .crown

/-- Gives what a transfer changes of a balance. -/
def difference (before after : Nat) : Int :=
  after - before

/-- Gives the share of an amount in a balance. -/
def share (amount balance : Nat) : ℚ :=
  amount / balance

/-- The limit of one transfer where nobody states another. -/
def defaultLimit : Limit :=
  { amount := 10 ^ 30 }

/-- An accepted transfer neither makes nor loses money, $`s' + t' = s + t`. -/
theorem total_eq_of_accepted {source target source' target' : Account} {amount : Nat}
    (accepted : decide source target amount = .accepted source' target') :
    source'.balance + target'.balance = source.balance + target.balance := by
  unfold decide at accepted
  split_ifs at accepted
  obtain ⟨rfl, rfl⟩ := Decision.accepted.inj accepted
  dsimp only
  omega

/-- An amount that is not 0, which holds a proof. -/
structure Positive where
  /-- The amount. -/
  amount : Nat
  /-- The amount is not 0. -/
  positive : 0 < amount

/-- Applies a function to an amount, and so takes a function. -/
def apply (change : Nat → Nat) (amount : Nat) : Nat :=
  change amount

/-- Gives the amount of a positive amount, and so takes a proof. -/
def amountOf (positive : Positive) : Nat :=
  positive.amount

/-- Gives a value of any type, and so takes a type. -/
def same {α : Type} (value : α) : α :=
  value

end Fixture.Transfer
