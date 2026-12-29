/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.PFunctor.Univariate.M

/-!
# M-Type

The module defines the item M of the catalog with its members, every definition that Mathlib gives
of the trees of any depth of a polynomial functor, their approximations by trees of a finite depth
among them.
-/

public section

namespace Catalog.Category

/-- A tree of any depth of a polynomial functor, infinite ones included, a shape with a tree at
every index of the shape.

{name}`PFunctor.M` -/
abbrev M := @PFunctor.M

/-- Grows a tree from a state by a step that gives from every state a shape with the next state at
every index of the shape.

{name}`PFunctor.M.corec` -/
abbrev M.corec := @PFunctor.M.corec

/-- Grows a tree from a state by a step, given the state before the step.

{name}`PFunctor.M.corecOn` -/
abbrev M.corecOn := @PFunctor.M.corecOn

/-- Grows a tree from a state by a step that hands every next state to the growth itself.

{name}`PFunctor.M.corec₁` -/
abbrev M.corec₁ := @PFunctor.M.corec₁

/-- Grows a tree from a state by a step that gives at every state either a whole tree, which ends
the growth, or a shape with the next states.

{name}`PFunctor.M.corec'` -/
abbrev M.corec' := @PFunctor.M.corec'

/-- Gives the shape at the root of a tree.

{name}`PFunctor.M.head` -/
abbrev M.head := @PFunctor.M.head

/-- Gives the subtree of a tree at an index of the shape at its root.

{name}`PFunctor.M.children` -/
abbrev M.children := @PFunctor.M.children

/-- Gives the subtree of a tree at a location, or a default tree where the location lies in another
shape than the shape at the root.

{name}`PFunctor.M.ichildren` -/
abbrev M.ichildren := @PFunctor.M.ichildren

/-- Gives the shape at the root of a tree together with its subtrees.

{name}`PFunctor.M.dest` -/
abbrev M.dest := @PFunctor.M.dest

/-- Builds a tree from the shape at its root and its subtrees.

{name}`PFunctor.M.mk` -/
abbrev M.mk := @PFunctor.M.mk

/-- Gives a result for every tree from a result for every shape with its subtrees.

{name}`PFunctor.M.cases` -/
abbrev M.cases := @PFunctor.M.cases

/-- Gives a result for a tree from a result for every shape with its subtrees, given the tree before
the results.

{name}`PFunctor.M.casesOn` -/
abbrev M.casesOn := @PFunctor.M.casesOn

/-- Gives a result for a tree from a result for every shape and every family of subtrees, each given
by itself.

{name}`PFunctor.M.casesOn'` -/
abbrev M.casesOn' := @PFunctor.M.casesOn'

/-- Gives the subtree at the end of a path through a tree, or a default tree where the path leaves
the tree.

{name}`PFunctor.M.isubtree` -/
abbrev M.isubtree := @PFunctor.M.isubtree

/-- Gives the shape at the end of a path through a tree, or the shape at the root of a default tree
where the path leaves the tree.

{name}`PFunctor.M.iselect` -/
abbrev M.iselect := @PFunctor.M.iselect

/-- A proof that a path stays within a tree.

{name}`PFunctor.M.IsPath` -/
abbrev M.IsPath := @PFunctor.M.IsPath

/-- A proof that two trees are the same down to a depth.

{name}`PFunctor.M.Agree'` -/
abbrev M.Agree' := @PFunctor.M.Agree'

/-- A proof that a relation of trees is a bisimulation, one whose related trees have the same shape
at their roots and related subtrees at every index.

{name}`PFunctor.M.IsBisimulation` -/
abbrev M.IsBisimulation := @PFunctor.M.IsBisimulation

/-- A tree as its approximations, one of every depth, each of which agrees with the next.

{name}`PFunctor.MIntl` -/
abbrev M.MIntl := @PFunctor.MIntl

/-- Gives the approximation of every depth of the tree that a shape and its subtrees build.

{name}`PFunctor.M.Approx.sMk` -/
abbrev M.Approx.sMk := @PFunctor.M.Approx.sMk

/-- An approximation of a tree, the tree cut off at a depth.

{name}`PFunctor.Approx.CofixA` -/
abbrev M.Approx.CofixA := @PFunctor.Approx.CofixA

/-- Gives the approximation of a depth that takes the default shape everywhere.

{name}`PFunctor.Approx.CofixA.default` -/
abbrev M.Approx.CofixA.default := @PFunctor.Approx.CofixA.default

/-- Gives the shape at the root of an approximation of a depth above 0.

{name}`PFunctor.Approx.head'` -/
abbrev M.Approx.head' := @PFunctor.Approx.head'

/-- Gives the subtree of an approximation of a depth above 0 at an index of the shape at its root.

{name}`PFunctor.Approx.children'` -/
abbrev M.Approx.children' := @PFunctor.Approx.children'

/-- A proof that an approximation of the next depth continues an approximation.

{name}`PFunctor.Approx.Agree` -/
abbrev M.Approx.Agree := @PFunctor.Approx.Agree

/-- A proof that every approximation of a sequence agrees with the next.

{name}`PFunctor.Approx.AllAgree` -/
abbrev M.Approx.AllAgree := @PFunctor.Approx.AllAgree

/-- Cuts an approximation off one level higher.

{name}`PFunctor.Approx.truncate` -/
abbrev M.Approx.truncate := @PFunctor.Approx.truncate

/-- Grows the approximation of a depth from a state by a step.

{name}`PFunctor.Approx.sCorec` -/
abbrev M.Approx.sCorec := @PFunctor.Approx.sCorec

/-- A path through a tree, the location taken at every level.

{name}`PFunctor.Approx.Path` -/
abbrev M.Approx.Path := @PFunctor.Approx.Path

end Catalog.Category
