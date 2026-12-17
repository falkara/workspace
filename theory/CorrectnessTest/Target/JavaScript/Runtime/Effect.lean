module

public import Correctness.Target.JavaScript.Runtime.Effect

/-!
# Effect

The module defines a host and a representation that satisfy the hypothesis of the runtime Effect,
so the theorems that rest on the hypothesis are not vacuous: a host whose functions of Effect give
an effect as an array that holds a value that tells its node apart and the values of the node, and
a representation whose computations read one value and may fail with a value of JavaScript, each
represented by the effect that runs as it, under an interpretation whose computations fail with
strings, so the hypothesis on a failure holds of a failure that the interpretation states.

## Implementation Notes

The host tells the nodes apart by the length of the array and the value at its head, the value
{lit}`undefined` or a boolean, which the model of JavaScript compares without strings.
-/

@[expose] public section

namespace Translator.CorrectnessTest.Target.JavaScript.Runtime.Effect

open Translator.Correctness.Target.JavaScript Translator.Correctness.Target.JavaScript.Runtime
  Translator.Target.JavaScript

/-- The value of the function of Effect of a name, a number of its own for every function that the
hypothesis names. -/
def functionOf (member : String) : Value :=
  if member = "succeed" then .number 0
  else if member = "fail" then .number 1
  else if member = "map" then .number 2
  else if member = "flatMap" then .number 3
  else if member = "zipWith" then .number 4
  else .undefined

/-- The host whose functions of Effect give the arrays of the nodes that the model builds. -/
def host : Host where
  symbol
    | .effect _ member => functionOf member
    | _ => .undefined
  call function _ arguments result :=
    (function = .number 0 ∧ ∃ held, arguments = [held] ∧ result = .array [.undefined, held]) ∨
    (function = .number 1 ∧ ∃ held, arguments = [held] ∧
      result = .array [.boolean false, held]) ∨
    (function = .number 2 ∧ ∃ self f, arguments = [self, f] ∧
      result = .array [.boolean true, self, f]) ∨
    (function = .number 3 ∧ ∃ self f, arguments = [self, f] ∧
      result = .array [.undefined, self, f]) ∨
    (function = .number 4 ∧ ∃ self that f, arguments = [self, that, f] ∧
      result = .array [.undefined, self, that, f])
  member _ _ _ := False

/-- The node of an effect of the host, by its array. -/
def node? : Value → Option Fiber.Node
  | .array [.undefined, held] => some (Fiber.succeed held)
  | .array [.boolean false, held] => some (Fiber.fail held)
  | .array [.boolean true, self, f] => some (Fiber.map self f)
  | .array [.undefined, self, f] => some (Fiber.flatMap self f)
  | .array [.undefined, self, that, f] => some (Fiber.zipWith self that f)
  | _ => none

/-- The failure with a string of the computations that read one value and may fail with a value of
JavaScript, as the failure with the string of JavaScript, whose catch runs the handler at a string
alone. -/
instance failing : MonadExceptOf String (ReaderT Unit (Except Value)) where
  throw e _ := .error (.string e)
  tryCatch c handler r := match c r with
    | .error (.string e) => handler e r
    | outcome => outcome

/-- The interpretation whose computations read one value and may fail with a value of JavaScript,
whose failures are strings, and that interprets no structure and no declaration. -/
def interpretation : Core.Interpretation where
  types := ⟨fun _ ↦ Unit, fun _ ↦ Unit, ReaderT Unit (Except Value)⟩
  monadInstance := inferInstance
  structures := []
  bundles := []
  globals := []
  failure := some ⟨.string, failing⟩

/-- The representation whose computations are the effects that run as them, and that represents
nothing else. -/
def representation : Representation interpretation where
  rational _ _ := False
  option _ _ := False
  result _ _ := False
  structures _ _ _ := False
  parameters _ _ _ := False
  monadic value effect c := Fiber.Agrees host node? (· = ·) value effect c
  takes _ _ _ := False
  collects _ _ _ := False
  steps _ _ _ _ := False

/-- The host and the representation satisfy the hypothesis of the runtime Effect. -/
def hypothesis : Runtime.Effect.Hypothesis host representation where
  Environment := Unit
  Error := Value
  run c := c
  run_pure _ := rfl
  run_map _ _ := rfl
  run_seq _ _ := rfl
  run_bind _ _ := rfl
  node? := node?
  succeed held := ⟨_, .host (fun _ _ _ ↦ nofun) (Or.inl ⟨rfl, held, rfl, rfl⟩), rfl⟩
  fail held := ⟨_, .host (fun _ _ _ ↦ nofun) (Or.inr (Or.inl ⟨rfl, held, rfl, rfl⟩)), rfl⟩
  map self f := ⟨_, .host (fun _ _ _ ↦ nofun)
    (Or.inr (Or.inr (Or.inl ⟨rfl, self, f, rfl, rfl⟩))), rfl⟩
  flatMap self f := ⟨_, .host (fun _ _ _ ↦ nofun)
    (Or.inr (Or.inr (Or.inr (Or.inl ⟨rfl, self, f, rfl, rfl⟩)))), rfl⟩
  zipWith self that f := ⟨_, .host (fun _ _ _ ↦ nofun)
    (Or.inr (Or.inr (Or.inr (Or.inr ⟨rfl, self, that, f, rfl, rfl⟩)))), rfl⟩
  error := (· = ·)
  monadic_iff _ _ _ := Iff.rfl
  run_throw failure := by
    cases failure
    exact fun represents ↦ ⟨_, rfl, represents⟩

/-- The hypothesis of the runtime Effect holds of a host and a representation. -/
theorem nonempty_hypothesis :
    ∃ (interpretation : Core.Interpretation) (host : Host)
      (representation : Representation interpretation),
      Nonempty (Runtime.Effect.Hypothesis host representation) :=
  ⟨_, _, _, ⟨hypothesis⟩⟩

end Translator.CorrectnessTest.Target.JavaScript.Runtime.Effect
