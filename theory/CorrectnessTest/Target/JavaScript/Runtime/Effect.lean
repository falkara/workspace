module

public import Correctness.Target.JavaScript.Runtime.Effect

/-!
# Effect

The module defines a host and a representation that satisfy the hypothesis of the runtime Effect,
so the theorems that rest on the hypothesis are not vacuous: a host whose functions of Effect give
an effect as an array that holds a value that tells its node apart and the values of the node, a
stream as a value that holds its state and its step, and the composite of functions as an arrow
function, and a representation whose computations read one value and may fail with a value of
JavaScript, each represented by the effect that runs as it, under an interpretation whose
computations fail with strings, so the hypothesis on a failure holds of a failure that the
interpretation states.

## Implementation Notes

The host tells the nodes apart by the length of the array and the value at its head, the value
{lit}`undefined` or a boolean, which the model of JavaScript compares without strings.

The composite of two functions is called with one argument and with two, and an arrow function of
the model takes as many as it has parameters, so the composite takes two where its first function
does, and an arrow function called with {lit}`undefined` past its arguments gives what it gives
without it.

The host makes no stream but those of the functions that the hypothesis names, so it gives no pull
of a stream of its own.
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
  else if member = "unfold" then .number 5
  else if member = "flow" then .number 6
  else if member = "getOrUndefined" then .number 7
  else if member = "mapAccum" then .number 8
  else if member = "scan" then .number 9
  else if member = "constant" then .number 10
  else .undefined

/-- Tells whether a function of the host or of the model is one that a call may give two arguments,
an arrow function or a function of the host of two arguments. -/
def takesTwo : Value → Bool
  | .closure .. | .number 2 | .number 3 | .number 5 | .number 6 => true
  | _ => false

/-- The composite of two functions, the arrow function that calls the second at what the first
gives, of two parameters where the first takes two arguments. -/
def compositeOf (first second : Value) : Value :=
  if takesTwo first then
    .closure [("first", first), ("second", second)]
      [.mk (.identifier "held") none, .mk (.identifier "other") none]
      (.expression (.call (.identifier "second")
        [.call (.identifier "first") [.identifier "held", .identifier "other"]]))
  else
    .closure [("first", first), ("second", second)] [.mk (.identifier "held") none]
      (.expression (.call (.identifier "second")
        [.call (.identifier "first") [.identifier "held"]]))

/-- The value that the call of a function of the host gives. -/
inductive Gives : Value → List Value → Value → Prop
  /-- The effect of a success. -/
  | succeed (held : Value) : Gives (.number 0) [held] (.array [.undefined, held])
  /-- The effect of a failure. -/
  | fail (held : Value) : Gives (.number 1) [held] (.array [.boolean false, held])
  /-- The effect of a map. -/
  | map (self f : Value) : Gives (.number 2) [self, f] (.array [.boolean true, self, f])
  /-- The effect of a bind. -/
  | flatMap (self f : Value) : Gives (.number 3) [self, f] (.array [.undefined, self, f])
  /-- The effect of a binary map. -/
  | zipWith (self that f : Value) :
    Gives (.number 4) [self, that, f] (.array [.undefined, self, that, f])
  /-- The stream of an unfold, which holds its state and its step. -/
  | unfold (state step : Value) : Gives (.number 5) [state, step] (.host 0 [state, step])
  /-- The stream of an accumulating map, which holds the stream that it reads, the function that
  gives its state, and its step. -/
  | mapAccum (inputs initial step : Value) :
    Gives (.number 8) [inputs, initial, step] (.host 2 [inputs, initial, step])
  /-- The stream of a scan, which holds the stream that it reads, the function that gives its state,
  and its step. -/
  | scan (inputs initial step : Value) :
    Gives (.number 9) [inputs, initial, step] (.host 3 [inputs, initial, step])
  /-- The function that gives a value. -/
  | constant (held : Value) :
    Gives (.number 10) [held] (.closure [("held", held)] [] (.expression (.identifier "held")))
  /-- The composite of two functions. -/
  | flow (first second : Value) : Gives (.number 6) [first, second] (compositeOf first second)
  /-- The composite of three functions. -/
  | flow₃ (first second third : Value) :
    Gives (.number 6) [first, second, third] (compositeOf (compositeOf first second) third)
  /-- The value of an option, which holds it or nothing. -/
  | getOrUndefined (held : Option Value) :
    Gives (.number 7) [.host 1 held.toList] (held.getD .undefined)

/-- The host whose functions of Effect give the arrays of the nodes that the model builds and the
streams that hold their sources. -/
def host : Host where
  symbol
    | .effect _ member => functionOf member
    | _ => .undefined
  call function _ arguments result := Gives function arguments result
  member _ _ _ := False

/-- The parameters of a function bind one argument as they bind it before {lit}`undefined`. -/
theorem bindParameters?_undefined (parameters : List Parameter) (held : Value) :
    bindParameters? parameters [held, .undefined] = bindParameters? parameters [held] := by
  match parameters with
  | [] | [.mk _ _] | .mk _ _ :: .mk _ _ :: _ => rfl

/-- The call of the composite of two functions at one argument gives what the second gives at what
the first gives. -/
theorem calls_compositeOf {first second held middle result : Value}
    (firstCalls : Calls host first .undefined [held] middle)
    (secondCalls : Calls host second .undefined [middle] result) :
    Calls host (compositeOf first second) .undefined [held] result := by
  by_cases two : takesTwo first = true
  · have firstCalls : Calls host first .undefined [held, .undefined] middle := by
      cases firstCalls with
      | closure binds gives => exact .closure ((bindParameters?_undefined _ _).trans binds) gives
      | host _ gives => cases gives <;> cases two
    rw [compositeOf, ite_eq_left two]
    exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.call (by simp) (by simp) (.identifier rfl)
        (.cons (.identifier rfl) (.cons (.identifier rfl) .nil)) firstCalls) .nil) secondCalls))
  · rw [compositeOf, ite_eq_right two]
    exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.call (by simp) (by simp) (.identifier rfl) (.cons (.identifier rfl) .nil)
        firstCalls) .nil) secondCalls))

/-- The call of the composite of two functions at two arguments gives what the second gives at what
the first gives. -/
theorem calls_compositeOf_two {first second held other middle result : Value}
    (firstCalls : Calls host first .undefined [held, other] middle)
    (secondCalls : Calls host second .undefined [middle] result) :
    Calls host (compositeOf first second) .undefined [held, other] result := by
  have two : takesTwo first = true := by
    cases firstCalls with
    | closure _ _ => rfl
    | host _ gives => cases gives <;> rfl
  rw [compositeOf, ite_eq_left two]
  exact .closure rfl (.expression (.call (by simp) (by simp) (.identifier rfl)
    (.cons (.call (by simp) (by simp) (.identifier rfl)
      (.cons (.identifier rfl) (.cons (.identifier rfl) .nil)) firstCalls) .nil) secondCalls))

/-- The node of an effect of the host, by its array. -/
def node? : Value → Option Fiber.Node
  | .array [.undefined, held] => some (Fiber.succeed held)
  | .array [.boolean false, held] => some (Fiber.fail held)
  | .array [.boolean true, self, f] => some (Fiber.map self f)
  | .array [.undefined, self, f] => some (Fiber.flatMap self f)
  | .array [.undefined, self, that, f] => some (Fiber.zipWith self that f)
  | _ => none

/-- The source of a stream of the host, by the values that it holds. -/
def source? : Value → Option Stream.Source
  | .host 0 [state, step] => some (.unfold state step)
  | .host 2 [inputs, initial, step] => (source? inputs).map (.mapAccum · initial step)
  | .host 3 [inputs, initial, step] => (source? inputs).map (.scan · initial step)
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

/-- The representation whose computations are the effects that run as them, whose options are the
values of the host that hold their value or nothing, and whose streams give the first elements of
their sources, and that represents nothing else. -/
def representation : Representation interpretation where
  rational _ _ := False
  option value held := value = .host 1 held.toList
  result _ _ := False
  structures _ _ _ := False
  parameters _ _ _ := False
  monadic value effect c := Fiber.Agrees host node? (· = ·) value effect c
  stream value stream xs := ∃ source, source? stream = some source ∧
    Stream.RepresentsStream host node? (fun _ _ ↦ False) value source xs
  sequence value stream xs := ∃ source, source? stream = some source ∧
    Stream.RepresentsSequence host node? (fun _ _ ↦ False) value source xs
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
  succeed held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.succeed held), rfl⟩
  fail held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.fail held), rfl⟩
  map self f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.map self f), rfl⟩
  flatMap self f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flatMap self f), rfl⟩
  zipWith self that f := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.zipWith self that f), rfl⟩
  source? := source?
  unfold state step := ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.unfold state step), by
    simp [source?]⟩
  mapAccum {inputs _} found initial step :=
    ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.mapAccum inputs initial step), by
      simp [source?, found]⟩
  scan {inputs _} found initial step :=
    ⟨_, _, .host (fun _ _ _ ↦ nofun) (Gives.scan inputs initial step), by simp [source?, found]⟩
  pulled _ _ := False
  stream_iff _ _ _ := Iff.rfl
  sequence_iff _ _ _ := Iff.rfl
  constant held := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.constant held),
    .closure rfl (.expression (.identifier rfl))⟩
  flow first second := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flow first second),
    fun _ _ _ ↦ calls_compositeOf, fun _ _ _ _ ↦ calls_compositeOf_two⟩
  flow₃ first second third := ⟨_, .host (fun _ _ _ ↦ nofun) (Gives.flow₃ first second third),
    fun _ _ _ _ firstCalls secondCalls ↦ calls_compositeOf
      (calls_compositeOf firstCalls secondCalls)⟩
  getOrUndefined {_ held} holds := by
    subst holds
    exact .host (fun _ _ _ ↦ nofun) (Gives.getOrUndefined held)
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
