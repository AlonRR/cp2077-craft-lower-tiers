module CraftLowerTiers

// The checks and the spending. The game's own code still does both; this only widens the check and tops up the inventory
// just before the game removes the cost.

@wrapMethod(CraftingSystem)
public final const func HasIngredients(const required: script_ref<array<IngredientData>>) -> Bool {
  return wrappedMethod(required) || CLTRecipe.Plan(this.m_playerCraftBook.GetOwner(), required, 1).IsCovered();
}

// The game returns 0 here as soon as one ingredient is short, which also blocks ammo; so its ammo limit is worked out again.
@wrapMethod(CraftingSystem)
public final const func GetMaxCraftingAmount(itemData: wref<gameItemData>) -> Int32 {
  let vanilla: Int32 = wrappedMethod(itemData);
  let owner: wref<GameObject> = this.m_playerCraftBook.GetOwner();
  let id: TweakDBID = ItemID.GetTDBID(itemData.GetID());
  let cost: array<IngredientData> = this.GetItemCraftingCost(itemData);
  let limit: Int32 = 10000000;
  let room: Int32;
  if TweakDBInterface.GetItemRecord(id).TagsContains(n"Ammo") {
    room = Cast<Int32>(itemData.GetStatValueByType(gamedataStatType.Quantity)) - GameInstance.GetTransactionSystem(this.GetGameInstance()).GetItemQuantity(owner, itemData.GetID());
    limit = Max(0, room / CraftingSystem.GetAmmoBulletAmount(id));
  }
  return Max(vanilla, CLTRecipe.Plan(owner, cost, 1).MaxBatch(limit));
}

// A perk can refund the cost by chance inside the game's code. The refunded components stay in the tier they were made into.
@wrapMethod(CraftingSystem)
private final func CraftItem(target: wref<GameObject>, itemRecord: ref<Item_Record>, amount: Int32, opt ammoBulletAmount: Int32) -> wref<gameItemData> {
  let cost: array<IngredientData> = this.GetItemCraftingCost(itemRecord);
  CLTRecipe.Plan(target, cost, amount).Convert();
  return wrappedMethod(target, itemRecord, amount, ammoBulletAmount);
}

@wrapMethod(CraftingSystem)
private final func UpgradeItem(owner: wref<GameObject>, itemID: ItemID) -> Void {
  let item: wref<gameItemData> = GameInstance.GetTransactionSystem(this.GetGameInstance()).GetItemData(owner, itemID);
  let cost: array<IngredientData> = this.GetItemFinalUpgradeCost(item);
  CLTRecipe.Plan(owner, cost, 1).Convert();
  wrappedMethod(owner, itemID);
}
