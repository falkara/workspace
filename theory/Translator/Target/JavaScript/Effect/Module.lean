/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Lowering.Module

import Translator.Target.JavaScript.Effect.Declaration
import Translator.Target.JavaScript.Runtime.Effect

/-!
# Module

The module defines the writing of a module of the core in the runtime Effect: the documentation of
every function at the monad of Effect, which Effect derives, and every declaration that Effect alone
writes, a structure of data, a refinement, a bundled structure, the constructor of a kind of system
in a monad, and a value.
-/

public section

namespace Translator.Target.JavaScript

/-- The writing of a module in the runtime Effect. -/
def Writing.effect : Writing where
  runtime := .effect
  computationDocumentationOf comments declaration _ := comments declaration .effect ""
  lowerDeclaration context comments module :=
    Effect.lowerDeclaration context comments module.functorClass

end Translator.Target.JavaScript
