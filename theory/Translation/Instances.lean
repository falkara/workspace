/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Mathlib.Mathlib.CategoryTheory.Types.Basic
public import Falkara.Simulation.Functor.EffectFunctor
public import Mathlib.CategoryTheory.Limits.Types.Products

import Translator.Source.Lean.Rule.Command

/-!
# Instances

The module states the action on a morphism of every functor that the theory gives an instance, as
an equation at a value, which {name}`rfl` proves, and gives every functor its equation, which a
translator reads as the body of the instance of the functor: the identity applies the morphism,
the composite applies the action of its second functor on the action of its first, the constant
functor keeps the value, the functor of the binary products applies the morphism to the second
component, the functor of the exponents to the result of the function, and the functor of the
binary coproducts and the effect functor map the value by the morphism. A test checks the laws of
every instance at the value that its equation binds, and of the composite at a sample, the functor
of a Mealy machine, the composite of the functor of the binary products and then the functor of
the exponents.

## Implementation Notes

The action of a functor of Mathlib on a morphism is a field of the functor, written in the terms of
Mathlib, such as the lift of a cone of the binary products, which no rule reads, so the module
states the action at a value in the terms that the rules read, and the kernel of Lean checks that
the equation holds by {name}`rfl`. The equation binds the morphism {lit}`f`, the value
{lit}`value`, and every functor and every type parameter that the instance takes by the name that
the instance takes it in a target, such as {lit}`FirstEndofunctor` and {lit}`R`, so a test gives
the requirements of a computation the type parameter of their name.

The value of a composite is the value of a functor that is a variable of its equation, which has no
data, so a test checks its laws at a sample, a composite of two functors with instances, which the
theory itself composes for a Mealy machine.

The value of a binary product takes the object of the functor, so its components are the fields
that the declaration of the functor names, and the map of a binary coproduct names its functor, the
sums, as Lean infers no functor from the object of the functor of Mathlib.

The module lies apart from the theory, as the equations serve a translator alone, as the rules of
{lit}`Translation.Rules` do. The map of the effect functor names its functor, the computations that
read requirements and may fail, as Lean infers no functor from the object of the functor of
Mathlib.
-/

@[expose] public section

namespace Translation.Instances

open CategoryTheory

universe u

/-- The identity functor applies a morphism. -/
theorem identity {X Y : Type u} (f : X ⟶ Y) (value : (CategoryTheory.Functor.id (Type u)).obj X) :
    ((CategoryTheory.Functor.id (Type u)).map f) value = f value :=
  rfl

/-- The composite of two functors applies the action of the second functor on the action of the
first. -/
theorem composite (FirstEndofunctor SecondEndofunctor : Type u ⥤ Type u) {X Y : Type u}
    (f : X ⟶ Y)
    (value : (CategoryTheory.Functor.comp FirstEndofunctor SecondEndofunctor).obj X) :
    ((CategoryTheory.Functor.comp FirstEndofunctor SecondEndofunctor).map f) value =
      (SecondEndofunctor.map (FirstEndofunctor.map f)) value :=
  rfl

/-- A constant functor keeps the value. -/
theorem constant {Constant X Y : Type u} (f : X ⟶ Y)
    (value : ((CategoryTheory.Functor.const (Type u)).obj Constant).obj X) :
    (((CategoryTheory.Functor.const (Type u)).obj Constant).map f) value = value :=
  rfl

/-- The functor of the binary products applies a morphism to the second component. -/
theorem binaryProduct {Factor X Y : Type u} (f : X ⟶ Y)
    (value : (Limits.Types.binaryProductFunctor.obj Factor).obj X) :
    ((Limits.Types.binaryProductFunctor.obj Factor).map f) value =
      ((value : Factor × X).1, f (value : Factor × X).2) :=
  rfl

/-- The functor of the exponents applies a morphism to the result of the function. -/
theorem exponent {Exponent X Y : Type u} (f : X ⟶ Y) (value : Exponent ⟶ X) :
    ((coyoneda.obj (Opposite.op Exponent)).map f) value =
      TypeCat.ofHom fun exponent ↦ f (value exponent) :=
  rfl

/-- The functor of the binary coproducts maps the value of a sum by a morphism. -/
theorem binaryCoproduct {Summand X Y : Type u} (f : X ⟶ Y)
    (value : (binaryCoproductFunctor Summand).obj X) :
    ((binaryCoproductFunctor Summand).map f) value =
      @Functor.map (Sum Summand) _ _ _ f value :=
  rfl

/-- The effect functor maps the value of a computation by a morphism. -/
theorem effect {E R X Y : Type u} (f : X ⟶ Y)
    (value : (ofTypeFunctor (Falkara.Simulation.EffectFunctor E R)).obj X) :
    ((ofTypeFunctor (Falkara.Simulation.EffectFunctor E R)).map f) value =
      @Functor.map (ReaderT R (Except E)) _ _ _ f value :=
  rfl

/-- The composite of the functor of the binary products and then the functor of the exponents, the
functor of a Mealy machine at the identity monad, at which a test checks the laws of the instance of
a composite. -/
abbrev compositeSample (Factor Exponent : Type u) : Type u ⥤ Type u :=
  CategoryTheory.Functor.comp (Limits.Types.binaryProductFunctor.obj Factor)
    (coyoneda.obj (Opposite.op Exponent))

end Translation.Instances

translation_instance CategoryTheory.Functor.id Translation.Instances.identity
translation_instance CategoryTheory.Functor.comp Translation.Instances.composite
translation_instance CategoryTheory.Functor.const Translation.Instances.constant
translation_instance CategoryTheory.Limits.Types.binaryProductFunctor
  Translation.Instances.binaryProduct
translation_instance CategoryTheory.coyoneda Translation.Instances.exponent
translation_instance CategoryTheory.binaryCoproductFunctor Translation.Instances.binaryCoproduct
translation_instance Falkara.Simulation.EffectFunctor Translation.Instances.effect
translation_sample CategoryTheory.Functor.comp Translation.Instances.compositeSample
