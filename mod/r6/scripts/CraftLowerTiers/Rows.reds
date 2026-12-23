module CraftLowerTiers

// The cost, in the game's own ingredient tiles. The game fills one tile for each of the recipe's ingredients and hides the
// spare ones. When the plan makes components, the tiles are filled again: each reads "in stock / asked for", the lower tiers
// it draws on take the spare tiles, "+5" is how many the plan makes, and an arrow points from a tier to the one made from it.

@addField(IngredientListItemLogicController)
private let m_cltGain: ref<inkText>;

@addField(IngredientListItemLogicController)
private let m_cltArrow: ref<inkImage>;

// The game hides a tile by hiding its root, and the marks with it; a tile it fills again must start without them.
@wrapMethod(IngredientListItemLogicController)
public final func SetupData(const data: script_ref<IngredientData>, tooltipsManager: wref<gameuiTooltipsManager>, itemAmount: Int32) -> Void {
  wrappedMethod(data, tooltipsManager, itemAmount);
  if IsDefined(this.m_cltGain) {
    this.m_cltGain.SetVisible(false);
  }
  if IsDefined(this.m_cltArrow) {
    this.m_cltArrow.SetVisible(false);
  }
}

@addMethod(IngredientListItemLogicController)
public func CLTCover() -> Void {
  this.m_root.SetState(n"Default");
  this.m_data.hasEnoughQuantity = true;
  inkTextRef.SetText(this.m_availability, "available");
}

@addMethod(IngredientListItemLogicController)
public func CLTShowGain(gain: Int32) -> Void {
  if !IsDefined(this.m_cltGain) {
    this.m_cltGain = new inkText();
    this.m_cltGain.SetName(n"craftLowerTiersGain");
    this.m_cltGain.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    this.m_cltGain.SetFontStyle(n"Medium");
    this.m_cltGain.SetFontSize(38);  // the size of the tile's own count
    this.m_cltGain.SetFitToContent(true);
    this.m_cltGain.SetInteractive(false);
    this.m_cltGain.SetAnchor(inkEAnchor.TopRight);
    this.m_cltGain.SetAnchorPoint(new Vector2(1.0, 0.0));
    this.m_cltGain.SetTranslation(new Vector2(-10.0, 2.0));
    this.m_cltGain.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
    this.m_cltGain.BindProperty(n"tintColor", n"MainColors.Green");
    this.m_cltGain.Reparent(this.GetRootCompoundWidget());
  }
  this.m_cltGain.SetText("+" + IntToString(gain));
  this.m_cltGain.SetVisible(true);
}

// The arrow the upgrade screen has between its two cards, half as large, in the middle of the gap to the next tier's tile.
// The image points down: turned to the right in a row, and up in a column.
@addMethod(IngredientListItemLogicController)
public func CLTShowArrow(row: Bool, gap: Float) -> Void {
  if !IsDefined(this.m_cltArrow) {
    this.m_cltArrow = new inkImage();
    this.m_cltArrow.SetName(n"craftLowerTiersArrow");
    this.m_cltArrow.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\atlas_common.inkatlas");
    this.m_cltArrow.SetTexturePart(n"icon_compare_lower");
    this.m_cltArrow.SetFitToContent(true);
    this.m_cltArrow.SetInteractive(false);
    this.m_cltArrow.SetAnchorPoint(new Vector2(0.5, 0.5));
    if row {
      this.m_cltArrow.SetAnchor(inkEAnchor.CenterRight);
      this.m_cltArrow.SetTranslation(new Vector2(gap / 2.0, 0.0));
      this.m_cltArrow.SetRotation(-90.0);
    } else {
      this.m_cltArrow.SetAnchor(inkEAnchor.TopCenter);
      this.m_cltArrow.SetTranslation(new Vector2(0.0, -gap / 2.0));
      this.m_cltArrow.SetRotation(180.0);
    }
    this.m_cltArrow.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
    this.m_cltArrow.BindProperty(n"tintColor", n"MainColors.Green");
    this.m_cltArrow.Reparent(this.GetRootCompoundWidget());
  }
  this.m_cltArrow.SetVisible(true);
}

// row: the tiles stand side by side (CRAFTING), lowest tier first; otherwise in a column (UPGRADES), highest tier first.
@addMethod(CraftingMainLogicController)
protected func CLTShowPlan(const ingredients: script_ref<array<IngredientData>>, amount: Int32, row: Bool) -> Void {
  let plan: ref<CLTRecipe> = CLTRecipe.Plan(this.m_craftingGameController.GetPlayer(), ingredients, amount);
  let tiles: array<ref<CLTTile>> = plan.Tiles(row);
  let controller: wref<IngredientListItemLogicController>;
  let gap: Float;
  let i: Int32 = 0;
  if ArraySize(tiles) > ArraySize(this.m_ingredientsControllerList) {
    // Not enough tiles for the whole plan: the recipe's own keep their places and only turn green.
    while i < ArraySize(Deref(ingredients)) {
      this.m_ingredientsControllerList[i].CLTCover();
      i += 1;
    }
    ArrayClear(tiles);
    i = 0;
  }
  gap = this.CLTSpaceTiles(row, ArraySize(tiles) > 0);
  while i < ArraySize(tiles) {
    controller = this.m_ingredientsControllerList[i];
    controller.SetupData(tiles[i].data, this.m_tooltipsManager, 1);
    controller.CLTCover();
    if tiles[i].gain > 0 {
      controller.CLTShowGain(tiles[i].gain);
    }
    if tiles[i].feedsNext {
      controller.CLTShowArrow(row, gap);
    }
    i += 1;
  }
}

// Makes room for the arrows, or puts the game's own spacing back. Returns the gap between two tiles.
@addMethod(CraftingMainLogicController)
private func CLTSpaceTiles(row: Bool, arrows: Bool) -> Float {
  let container: ref<inkCompoundWidget> = inkWidgetRef.Get(this.m_ingredientsListContainer) as inkCompoundWidget;
  let own: Float = row ? 20.0 : 10.0;  // the spacing in the game's layout
  let gap: Float = arrows ? (row ? 48.0 : 36.0) : own;
  if IsDefined(container) {
    if row {
      container.SetChildMargin(new inkMargin(0.0, 0.0, gap, 0.0));
      // The last tile has the margin too, which would push the row off the middle of the button.
      container.SetTranslation(new Vector2((gap - own) / 2.0, 0.0));
    } else {
      container.SetChildMargin(new inkMargin(0.0, gap, 0.0, 0.0));
      // The same for the first tile of the column, which stays where the game puts it.
      container.SetTranslation(new Vector2(0.0, own - gap));
    }
  }
  return gap;
}

@wrapMethod(CraftingLogicController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>, itemAmount: Int32) -> Void {
  wrappedMethod(ingredient, itemAmount);
  this.CLTShowPlan(ingredient, itemAmount, true);
}

@wrapMethod(UpgradingScreenController)
private final func SetupIngredients(const ingredient: script_ref<array<IngredientData>>) -> Void {
  wrappedMethod(ingredient);
  this.CLTShowPlan(ingredient, 1, false);
}
