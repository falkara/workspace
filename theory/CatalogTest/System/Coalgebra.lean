module

import Catalog.System.Coalgebra

open CategoryTheory.Endofunctor

example : @Catalog.System.Coalgebra = @Coalgebra := rfl

example : @Catalog.System.Coalgebra.Hom = @Coalgebra.Hom := rfl

example : @Catalog.System.Coalgebra.Hom.id = @Coalgebra.Hom.id := rfl

example : @Catalog.System.Coalgebra.Hom.comp = @Coalgebra.Hom.comp := rfl

example : @Catalog.System.Coalgebra.isoMk = @Coalgebra.isoMk := rfl

example : @Catalog.System.Coalgebra.forget = @Coalgebra.forget := rfl

example : @Catalog.System.Coalgebra.functorOfNatTrans = @Coalgebra.functorOfNatTrans := rfl

example : @Catalog.System.Coalgebra.functorOfNatTransId = @Coalgebra.functorOfNatTransId := rfl

example : @Catalog.System.Coalgebra.functorOfNatTransComp = @Coalgebra.functorOfNatTransComp := rfl

example : @Catalog.System.Coalgebra.functorOfNatTransEq = @Coalgebra.functorOfNatTransEq := rfl

example : @Catalog.System.Coalgebra.equivOfNatIso = @Coalgebra.equivOfNatIso := rfl

example : @Catalog.System.Coalgebra.Terminal.strInv = @Coalgebra.Terminal.strInv := rfl
