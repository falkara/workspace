<p align="center">
  <img alt="Falkara Workspace" src=".github/assets/falkara-workspace.jpg" width="560">
</p>

<h3 align="center">Right by design. Correct by proof.</h3>

<p align="center">Build software from proven pieces, whether you write no code or all of it.</p>

<p align="center">
  <a href="https://discord.gg/U6z6eNRdWb"><img src=".github/assets/badges/discord.svg" alt="Discord: Falkara"></a> <a href="https://x.com/theFalkara"><img src=".github/assets/badges/x.svg" alt="X: @theFalkara"></a>
</p>

---

Falkara Workspace is a platform for building software from pieces of established mathematics. Each piece is defined in Lean on top of Mathlib, follows a published work, and cites it, so nothing is improvised and nothing is a workaround. The code you run is generated from that definition.

Agents write code faster than anyone can review it, and tests catch only what someone thought to test. In Falkara, agents compose software from proven pieces and write the missing ones in Lean. Lean's kernel checks every proof, and a proof never expires: once a piece is in, everything built on it can rely on it.

- **One definition, every monad.** A system is written once and runs pure, failing, or with services, from the same definition.
- **Laws, not tests.** What a piece promises is a theorem; tests only bind the generated code to it.
- **Code generated, not written.** The code of every piece is generated from its definition by a translator.
- **Wiring checked by proof.** A system composed in the editor becomes one term, which the proof checker verifies before it runs.
- **Every source cited.** Each definition cites the work it follows, and the build checks that the work exists.

## Foundation

The theory of Falkara rests on two libraries of Lean, and each layer builds on the layers beneath it.

![Falkara stands on CSLib and Mathlib, and CSLib stands on Mathlib.](.github/assets/foundation.svg)

↗ [The mathlib Community, 2020](https://doi.org/10.1145/3372885.3373824) ↗ [Barrett et al., 2026](https://arxiv.org/abs/2602.04846)

The theory takes every notion from the lowest layer that states it in the form the theory needs:

1. **Mathlib** is the base and the source of truth. The theory takes the mathematics from Mathlib, such as the [coalgebra of an endofunctor](https://leanprover-community.github.io/mathlib4_docs/Mathlib/CategoryTheory/Endofunctor/Algebra.html#CategoryTheory.Endofunctor.Coalgebra), the form of every system.
2. **CSLib** builds on Mathlib and adds the notions of computer science that Mathlib lacks. The theory takes the [morphism of monads](https://github.com/leanprover/cslib/blob/main/Cslib/Foundations/Control/Monad/IsMonadHom.lean) from CSLib, by which it [specifies every runtime](theory/Correctness/Specification.lean).
3. **Falkara** defines from published works what both libraries lack and proves its laws, such as the [Mealy machine](theory/Falkara/Simulation/Coalgebra/MealyMachine.lean), a coalgebra of Mathlib. This layer also holds the translator that generates the code.

## Code Generation

One design leads to two kinds of target, and the kinds differ in what writes the code.

![One design leads to two kinds of target. The compiler of Lean compiles it to C, as a native program, WebAssembly, or a library. The rules of Falkara translate it to readable JavaScript or Python.](.github/assets/targets.svg)

↗ [de Moura and Ullrich, 2021](https://doi.org/10.1007/978-3-030-79876-5_37)

- **Translated** targets are written by the rules of Falkara as readable code. The target [JavaScript](theory/Translator/Target/JavaScript) writes TypeScript with its types, and the target [Python](theory/Translator/Target/Python) covers functions over booleans and numbers.
- **Compiled** targets are written by the compiler of Lean, which turns a library into [C](theory/Design/Native). The C becomes a library for a native program, or WebAssembly in a package of TypeScript with its types. Whole programs are planned.

## License

Falkara Workspace is licensed under [the Apache License 2.0](LICENSE). Certain components may be subject to additional terms, as set out in the LICENSE file of their directory.
