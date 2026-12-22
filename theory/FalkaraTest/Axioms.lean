module

import Catalog
import Correctness
import Design
import Examples
import Falkara
import Fixture
import Translation
import Translator

meta import Lean.Compiler.ModPkgExt
meta import Lean.Util.CollectAxioms

/-!
# Axioms

Every declaration of every library rests on the three axioms of Lean alone, not on one of its own,
on {name}`sorryAx`, or on the compiler, as {tactic}`native_decide` does. The audit takes
{name}`sorryAx` itself as well, so that it always has one fault to find.
-/

open Lean

/--
info: (["Catalog", "Correctness", "Design", "Examples", "Falkara", "Fixture", "Translation",
"Translator"],
  [(`sorryAx, #[`sorryAx])])
-/
#guard_msgs in
#eval show CoreM (List String × List (Name × Array Name)) from do
  let environment ← getEnv
  let header := environment.header
  let allowed := [``propext, ``Classical.choice, ``Quot.sound]
  let ours := (header.moduleNames.zip header.moduleData).toList.zipIdx.filter fun (_, index) ↦
    environment.getModulePackageByIdx? index == environment.getModulePackage?
  let names := ``sorryAx :: ours.flatMap fun ((_, data), _) ↦ data.constNames.toList
  let faults ← names.filterMapM fun name ↦ do
    let axioms := (← collectAxioms name).filter (!allowed.contains ·)
    return if axioms.isEmpty then none else some (name, axioms)
  return ((ours.map (·.1.1.getRoot.toString)).eraseDups.mergeSort, faults)
