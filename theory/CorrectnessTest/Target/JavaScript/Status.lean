module

public meta import Correctness.Target.JavaScript.Status

/-!
# Status

The module defines the table of what the certificate holds of the assumption of the rule of every
primitive in every runtime of the target JavaScript, as Markdown, a row for every primitive in the
order of its declaration and a column for every runtime: proved in the model of JavaScript, proved
given the model of the runtime, assumed, unstated, or unavailable where the runtime implements the
primitive by no rule.

## Implementation Notes

The check compares the table with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses, so a change of a rule or of a status changes the table, which the check then refuses until
the table is written anew.
-/

public section

open Translator Translator.Target Translator.Correctness.Target.JavaScript

/-- Gives the cell of the table of a primitive in a runtime, given its certificate. -/
meta def cellOf {runtime : JavaScript.Runtime} (certificate : Certificate runtime)
    (primitive : Core.Primitive) : String :=
  match runtime.rule primitive with
  | .unavailable _ => "unavailable"
  | .implemented .. => match certificate.status primitive with
    | .proved => "proved"
    | .conditional => "proved given the runtime model"
    | .assumed => "assumed"
    | .unstated => "unstated"

/--
info: | Primitive | Effect | Plain objects |
| --- | --- | --- |
| `rationalLiteral` | assumed | unavailable |
| `rationalFraction` | assumed | unavailable |
| `rationalNegate` | assumed | unavailable |
| `rationalAdd` | assumed | unavailable |
| `rationalSubtract` | assumed | unavailable |
| `rationalMultiply` | assumed | unavailable |
| `optionSome` | assumed | unavailable |
| `optionNone` | assumed | unavailable |
| `streamMap` | proved given the runtime model | unavailable |
| `sequenceMap` | proved given the runtime model | unavailable |
| `streamZip` | assumed | unavailable |
| `streamCons` | assumed | unavailable |
| `streamTail` | assumed | unavailable |
| `sequenceDestruct` | unavailable | unavailable |
| `streamConst` | assumed | unavailable |
| `sequenceNil` | assumed | unavailable |
| `sequenceCons` | assumed | unavailable |
| `optionMap` | proved given the runtime model | unavailable |
| `streamUnfold` | proved given the runtime model | unavailable |
| `sequenceUnfold` | proved given the runtime model | unavailable |
| `sumGetRight` | proved given the runtime model | unavailable |
| `sumRight` | assumed | unavailable |
| `streamMapAccum` | proved given the runtime model | unavailable |
| `streamScan` | proved given the runtime model | unavailable |
| `monadPure` | proved given the runtime model | proved given the runtime model |
| `monadMap` | proved given the runtime model | proved given the runtime model |
| `monadBind` | proved given the runtime model | proved given the runtime model |
| `computationFail` | proved given the runtime model | proved given the runtime model |
| `monadicStreamUnfold` | proved given the runtime model | unavailable |
| `monadicStreamUnfoldOption` | proved given the runtime model | unavailable |
| `monadicStreamMapAccum` | proved given the runtime model | unavailable |
| `monadicStreamScan` | proved given the runtime model | unavailable |
| `monadicStreamMap` | proved given the runtime model | unavailable |
| `optionGetD` | assumed | unavailable |
| `sumMap` | proved given the runtime model | unavailable |
| `sumLeft` | assumed | unavailable |
| `resumptionUnfold` | proved given the runtime model | unavailable |
| `monadicResumptionUnfold` | proved given the runtime model | unavailable |
| `rationalDivide` | assumed | unavailable |
| `rationalQuotient` | assumed | unavailable |
| `rationalPower` | assumed | unavailable |
| `rationalMinimum` | assumed | unavailable |
| `rationalMaximum` | assumed | unavailable |
| `rationalLessThan` | assumed | unavailable |
| `rationalLessEqual` | assumed | unavailable |
| `rationalEquals` | assumed | unavailable |
| `booleanOr` | proved | proved |
| `booleanCond` | proved | proved |
| `optionMap₂` | assumed | unavailable |
| `monadMap₂` | proved given the runtime model | proved given the runtime model |
| `resumptionOutputs` | assumed | unavailable |
| `monadicResumptionOutputs` | assumed | unavailable |
| `booleanTrue` | proved | proved |
| `booleanFalse` | proved | proved |
| `stringCharacters` | assumed | unavailable |
| `stringOfCharacters` | assumed | unavailable |
| `arrayLength` | assumed | unavailable |
| `naturalLessEqual` | proved | proved |
| `booleanAnd` | proved | proved |
| `booleanNot` | proved | proved |
| `booleanImplies` | proved | proved |
| `booleanExclusiveOr` | proved | proved |
| `booleanEquivalent` | proved | proved |
| `booleanDifference` | proved | proved |
| `arrayEvery` | assumed | unavailable |
| `arrayContains` | assumed | unavailable |
| `arrayHead` | assumed | unavailable |
| `arrayLast` | assumed | unavailable |
| `optionAny` | assumed | unavailable |
| `arrayTakeWhile` | assumed | unavailable |
| `arrayMap` | assumed | unavailable |
| `characterToUpper` | assumed | unavailable |
| `characterEquals` | proved | proved |
| `characterNotEquals` | proved | proved |
| `integerLiteral` | assumed | unavailable |
| `integerOfNatural` | assumed | unavailable |
| `integerNegate` | assumed | unavailable |
| `integerAdd` | assumed | unavailable |
| `integerSubtract` | assumed | unavailable |
| `integerMultiply` | assumed | unavailable |
| `integerFloorDivide` | assumed | unavailable |
| `integerModulo` | assumed | unavailable |
| `integerShiftLeft` | assumed | unavailable |
| `integerLessThan` | assumed | unavailable |
| `integerLessEqual` | assumed | unavailable |
| `integerEquals` | assumed | unavailable |
| `naturalAdd` | assumed | unavailable |
| `naturalSubtract` | assumed | unavailable |
| `naturalMultiply` | assumed | unavailable |
| `rationalOfInteger` | assumed | unavailable |
| `rationalFloor` | assumed | unavailable |
| `rationalCeil` | assumed | unavailable |
| `integerSize` | assumed | unavailable |
| `integerNthRoot` | assumed | unavailable |
| `integerToNatural` | assumed | unavailable |
| `rationalNthRoot` | assumed | unavailable |
| `rationalLogarithm` | assumed | unavailable |
| `optionBind` | assumed | unavailable |
| `naturalIterate` | assumed | unavailable |
| `orderingLess` | proved | proved |
| `orderingEqual` | proved | proved |
| `orderingGreater` | proved | proved |
| `rationalCompare` | assumed | unavailable |
| `orderingCases` | proved | proved |
| `monadMapConst` | proved given the runtime model | proved given the runtime model |
| `monadSeq` | proved given the runtime model | proved given the runtime model |
| `monadSeqLeft` | proved given the runtime model | proved given the runtime model |
| `monadSeqRight` | proved given the runtime model | proved given the runtime model |
| `computationTryCatch` | proved given the runtime model | proved given the runtime model |
-/
#guard_msgs in
#eval IO.print ("| Primitive | Effect | Plain objects |\n| --- | --- | --- |\n" ++
  String.join (Core.Primitive.all.map fun primitive ↦
    s!"| `{primitive.word}` | {cellOf Certificate.effect primitive} | \
      {cellOf Certificate.plain primitive} |\n"))
