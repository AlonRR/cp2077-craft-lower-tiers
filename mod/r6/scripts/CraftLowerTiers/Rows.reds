module CraftLowerTiers

// The ingredient rows. The game draws them first; a row the plan touches then loses its red state and gets a yellow line.

@addField(IngredientListItemLogicController)
private let m_cltNote: ref<inkText>;

@addMethod(IngredientListItemLogicController)
public func CLTShowNote(note: String) -> Void {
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
    this.m_cltNote.SetAnchor(inkEAnchor.BottomLeft);
    this.m_cltNote.SetAnchorPoint(new Vector2(0.0, 1.0));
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

@addMethod(CraftingMainLogicController)
protected func CLTShowPlan(const ingredients: script_ref<array<IngredientData>>, amount: Int32) -> Void {
  let note: String;
  let plan: ref<CLTRecipe> = CLTRecipe.Plan(this.m_craftingGameController.GetPlayer(), ingredients, amount);
  let i: Int32 = 0;
  while i < ArraySize(Deref(ingredients)) && i < ArraySize(this.m_ingredientsControllerList) {
    note = plan.RowNote(Deref(ingredients)[i].id.GetID());
    if NotEquals(note, "") {
      this.m_ingredientsControllerList[i].CLTShowNote(note);
    }
    i += 1;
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
