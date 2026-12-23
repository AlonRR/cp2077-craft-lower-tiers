module CraftLowerTiers

// The cost, in the game's own ingredient tiles. The game fills one tile for each of the recipe's ingredients and hides the
// spare ones. When the plan makes components, the tiles are filled again: each reads "in stock / asked for", and the lower
// tiers it draws on take the spare tiles, so nothing here is drawn by the mod.

@addMethod(IngredientListItemLogicController)
public func CLTCover() -> Void {
  this.m_root.SetState(n"Default");
  this.m_data.hasEnoughQuantity = true;
  inkTextRef.SetText(this.m_availability, "available");
}

@addMethod(CraftingMainLogicController)
protected func CLTShowPlan(const ingredients: script_ref<array<IngredientData>>, amount: Int32) -> Void {
  let plan: ref<CLTRecipe> = CLTRecipe.Plan(this.m_craftingGameController.GetPlayer(), ingredients, amount);
  let tiles: array<IngredientData> = plan.Tiles();
  let own: Int32 = ArraySize(Deref(ingredients));
  let spare: Int32 = own;
  let slot: Int32;
  let i: Int32;
  for tile in tiles {
    slot = -1;
    i = 0;
    while i < own {
      if Equals(Deref(ingredients)[i].id.GetID(), tile.id.GetID()) {
        slot = i;
      }
      i += 1;
    }
    if slot < 0 {
      slot = spare;
      spare += 1;
    }
    if slot < ArraySize(this.m_ingredientsControllerList) {
      // The game's own tile stays as it is when the numbers are the same: its hover text may show a perk's discount.
      if slot >= own || Deref(ingredients)[slot].quantity * amount != tile.quantity {
        this.m_ingredientsControllerList[slot].SetupData(tile, this.m_tooltipsManager, 1);
      }
      this.m_ingredientsControllerList[slot].CLTCover();
    }
  }
}

@wrapMethod(CraftingLogicController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>, itemAmount: Int32) -> Void {
  wrappedMethod(ingredient, itemAmount);
  this.CLTShowPlan(ingredient, itemAmount);
}

@wrapMethod(UpgradingScreenController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>) -> Void {
  wrappedMethod(ingredient);
  this.CLTShowPlan(ingredient, 1);
}
