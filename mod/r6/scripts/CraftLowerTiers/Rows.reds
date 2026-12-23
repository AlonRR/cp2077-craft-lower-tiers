module CraftLowerTiers

// The ingredient rows, drawn as small square tiles. The game draws them first; a tile the plan touches then loses its red
// state and gets a yellow note next to it.

@addField(IngredientListItemLogicController)
private let m_cltNote: ref<inkText>;

@addMethod(IngredientListItemLogicController)
public func CLTShowNote(note: String, below: Bool) -> Void {
  this.m_root.SetState(n"Default");
  this.m_data.hasEnoughQuantity = true;
  inkTextRef.SetText(this.m_availability, "available");
  if !IsDefined(this.m_cltNote) {
    this.m_cltNote = new inkText();
    this.m_cltNote.SetName(n"craftLowerTiersNote");
    this.m_cltNote.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    this.m_cltNote.SetFontStyle(n"Medium");
    this.m_cltNote.SetFontSize(28);
    this.m_cltNote.SetFitToContent(true);
    this.m_cltNote.SetInteractive(false);
    // Outside the tile and no wider than it (216 units), so it covers neither the count nor the next tile.
    this.m_cltNote.SetWrapping(true, 210.0, textWrappingPolicy.Default);
    this.m_cltNote.SetHorizontalAlignment(textHorizontalAlignment.Center);
    if below {
      this.m_cltNote.SetAnchor(inkEAnchor.BottomCenter);
      this.m_cltNote.SetAnchorPoint(new Vector2(0.5, 0.0));
      this.m_cltNote.SetTranslation(new Vector2(0.0, 10.0));
    } else {
      this.m_cltNote.SetAnchor(inkEAnchor.TopCenter);
      this.m_cltNote.SetAnchorPoint(new Vector2(0.5, 1.0));
      this.m_cltNote.SetTranslation(new Vector2(0.0, -10.0));
    }
    this.m_cltNote.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
    this.m_cltNote.BindProperty(n"tintColor", n"MainColors.Yellow");
    this.m_cltNote.Reparent(this.GetRootCompoundWidget());
  }
  this.m_cltNote.SetText(note);
  this.m_cltNote.SetVisible(true);
}

@wrapMethod(IngredientListItemLogicController)
public final func SetupData(const data: script_ref<IngredientData>, tooltipsManager: wref<gameuiTooltipsManager>, itemAmount: Int32) -> Void {
  wrappedMethod(data, tooltipsManager, itemAmount);
  if IsDefined(this.m_cltNote) {
    this.m_cltNote.SetVisible(false);
  }
}

// A long note needs free space: above the tile when crafting (the button is below), below it when upgrading (the tabs are above).
@addMethod(CraftingMainLogicController)
protected func CLTShowPlan(const ingredients: script_ref<array<IngredientData>>, amount: Int32, below: Bool) -> Void {
  let note: String;
  let plan: ref<CLTRecipe> = CLTRecipe.Plan(this.m_craftingGameController.GetPlayer(), ingredients, amount);
  let i: Int32 = 0;
  while i < ArraySize(Deref(ingredients)) && i < ArraySize(this.m_ingredientsControllerList) {
    note = plan.RowNote(Deref(ingredients)[i].id.GetID());
    if NotEquals(note, "") {
      this.m_ingredientsControllerList[i].CLTShowNote(note, below);
    }
    i += 1;
  }
}

@wrapMethod(CraftingLogicController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>, itemAmount: Int32) -> Void {
  wrappedMethod(ingredient, itemAmount);
  this.CLTShowPlan(ingredient, itemAmount, false);
}

@wrapMethod(UpgradingScreenController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>) -> Void {
  wrappedMethod(ingredient);
  this.CLTShowPlan(ingredient, 1, true);
}
