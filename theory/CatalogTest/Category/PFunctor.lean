module

import Catalog.Category.PFunctor

universe u v

example : @Catalog.Category.PFunctor.{u, v} = @PFunctor.{u, v} := rfl

example : @Catalog.Category.PFunctor.Obj = @PFunctor.Obj := rfl

example : @Catalog.Category.PFunctor.Obj.mk = @PFunctor.Obj.mk := rfl

example : @Catalog.Category.PFunctor.Obj.rec = @PFunctor.Obj.rec := rfl

example : @Catalog.Category.PFunctor.Obj.fst = @PFunctor.Obj.fst := rfl

example : @Catalog.Category.PFunctor.Obj.snd = @PFunctor.Obj.snd := rfl

example : @Catalog.Category.PFunctor.Obj.iget = @PFunctor.Obj.iget := rfl

example : @Catalog.Category.PFunctor.map = @PFunctor.map := rfl

example : @Catalog.Category.PFunctor.Idx = @PFunctor.Idx := rfl

example : @Catalog.Category.PFunctor.comp = @PFunctor.comp := rfl

example : @Catalog.Category.PFunctor.comp.mk = @PFunctor.comp.mk := rfl

example : @Catalog.Category.PFunctor.comp.get = @PFunctor.comp.get := rfl
