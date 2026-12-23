module CraftLowerTiers

// One component family: its stock, what the recipe needs of it, and the plan.
public class CLTFamily {
  public let ids: array<TweakDBID>;
  public let firstTier: Int32;
  public let have: array<Int32>;
  public let need: array<Int32>;
  public let total: array<Int32>;  // need, for the planned number of crafts
  public let made: array<Int32>;

  public static func Create(ids: array<TweakDBID>, firstTier: Int32) -> ref<CLTFamily> {
    let self = new CLTFamily();
    self.ids = ids;
    self.firstTier = firstTier;
    ArrayResize(self.have, ArraySize(ids));
    ArrayResize(self.need, ArraySize(ids));
    return self;
  }
}

// A whole recipe against the player's inventory. Planned over all its ingredients at once and all or nothing: when any
// ingredient cannot be covered, nothing is converted.
public class CLTRecipe {
  private let m_owner: wref<GameObject>;
  private let m_rate: Int32;
  private let m_families: array<ref<CLTFamily>>;
  private let m_others: array<IngredientData>;  // weapons, clothing and anything else no family covers
  private let m_covered: Bool;

  // amount: how many crafts to plan for.
  public static func Plan(owner: wref<GameObject>, const cost: script_ref<array<IngredientData>>, amount: Int32) -> ref<CLTRecipe> {
    let self = new CLTRecipe();
    self.m_owner = owner;
    self.m_rate = CLTSettings.Rate(owner.GetGame());
    self.AddFamilies();
    self.Read(cost);
    self.Solve(amount);
    return self;
  }

  public func IsCovered() -> Bool {
    return this.m_covered;
  }

  private func AddFamilies() -> Void {
    ArrayPush(this.m_families, CLTFamily.Create([t"Items.CommonMaterial1", t"Items.UncommonMaterial1", t"Items.RareMaterial1", t"Items.EpicMaterial1", t"Items.LegendaryMaterial1"], 1));
    ArrayPush(this.m_families, CLTFamily.Create([t"Items.RareMaterial2", t"Items.EpicMaterial2", t"Items.LegendaryMaterial2"], 3));
    ArrayPush(this.m_families, CLTFamily.Create([t"Items.QuickHackUncommonMaterial1", t"Items.QuickHackRareMaterial1", t"Items.QuickHackEpicMaterial1", t"Items.QuickHackLegendaryMaterial1"], 2));
  }

  private func Stock(id: TweakDBID) -> Int32 {
    return GameInstance.GetTransactionSystem(this.m_owner.GetGame()).GetItemQuantityWithDuplicates(this.m_owner, ItemID.CreateQuery(id));
  }

  private func Read(const cost: script_ref<array<IngredientData>>) -> Void {
    let family: ref<CLTFamily>;
    let tier: Int32;
    let i: Int32 = 0;
    while i < ArraySize(Deref(cost)) {
      if this.Find(Deref(cost)[i].id.GetID(), family, tier) {
        family.need[tier] += Deref(cost)[i].quantity;
      } else {
        ArrayPush(this.m_others, Deref(cost)[i]);
      }
      i += 1;
    }
    for family in this.m_families {
      i = 0;
      while i < ArraySize(family.ids) {
        family.have[i] = this.Stock(family.ids[i]);
        i += 1;
      }
    }
  }

  private func Find(id: TweakDBID, out family: ref<CLTFamily>, out tier: Int32) -> Bool {
    let i: Int32 = 0;
    while i < ArraySize(this.m_families) {
      tier = ArrayFindFirst(this.m_families[i].ids, id);
      if tier >= 0 {
        family = this.m_families[i];
        return true;
      }
      i += 1;
    }
    return false;
  }

  private func Solve(amount: Int32) -> Void {
    let scaled: array<Int32>;
    let i: Int32;
    this.m_covered = true;
    for other in this.m_others {
      if this.Stock(other.id.GetID()) < CLTPlanner.Scale(other.quantity, amount) {
        this.m_covered = false;
      }
    }
    for family in this.m_families {
      ArrayClear(scaled);
      i = 0;
      while i < ArraySize(family.need) {
        ArrayPush(scaled, CLTPlanner.Scale(family.need[i], amount));
        i += 1;
      }
      family.total = scaled;
      family.made = CLTPlanner.Made(family.have, scaled, this.m_rate);
      if ArraySize(family.made) == 0 {
        this.m_covered = false;
      }
    }
  }

  // The most crafts that can be covered, up to limit.
  public func MaxBatch(limit: Int32) -> Int32 {
    let result: Int32 = limit;
    for other in this.m_others {
      if other.quantity > 0 {
        result = Min(result, this.Stock(other.id.GetID()) / other.quantity);
      }
    }
    for family in this.m_families {
      result = CLTPlanner.MaxBatch(family.have, family.need, this.m_rate, result);
    }
    return result;
  }

  // Swap the components in the inventory. Afterwards it holds what the recipe needs, and the game's own code spends that.
  public func Convert() -> Void {
    let changes: array<Int32>;
    let i: Int32;
    let inventory: ref<TransactionSystem> = GameInstance.GetTransactionSystem(this.m_owner.GetGame());
    if !this.m_covered {
      return;
    }
    for family in this.m_families {
      changes = CLTPlanner.Changes(family.made, this.m_rate);
      i = 0;
      while i < ArraySize(changes) {
        if changes[i] < 0 {
          inventory.RemoveItemByTDBID(this.m_owner, family.ids[i], -changes[i], true);
        }
        if changes[i] > 0 {
          inventory.GiveItemByTDBID(this.m_owner, family.ids[i], changes[i]);
        }
        i += 1;
      }
    }
  }

  // The whole cost as the game's ingredient tiles: the recipe's own components, then every lower tier the plan draws on.
  // Quantities are for all the planned crafts. Empty when nothing has to be made.
  public func Tiles() -> array<IngredientData> {
    let tiles: array<IngredientData>;
    let lower: array<IngredientData>;
    let asked: array<Int32>;
    let i: Int32;
    if !this.m_covered {
      return tiles;
    }
    for family in this.m_families {
      asked = CLTPlanner.Asked(family.made, family.total, this.m_rate);
      i = ArraySize(asked) - 1;
      while i >= 0 {
        if family.total[i] > 0 {
          ArrayPush(tiles, this.Tile(family, i, asked[i]));
        } else {
          if asked[i] > 0 {
            ArrayPush(lower, this.Tile(family, i, asked[i]));
          }
        }
        i -= 1;
      }
    }
    if ArraySize(lower) == 0 {
      ArrayClear(tiles);
    }
    for tile in lower {
      ArrayPush(tiles, tile);
    }
    return tiles;
  }

  private func Tile(family: ref<CLTFamily>, tier: Int32, asked: Int32) -> IngredientData {
    let tile: IngredientData;
    tile.id = TweakDBInterface.GetItemRecord(family.ids[tier]);
    tile.quantity = asked;
    tile.baseQuantity = asked;
    tile.inventoryQuantity = family.have[tier];
    return tile;
  }

  // The text for one ingredient's row; empty when the plan does not touch it.
  public func RowNote(id: TweakDBID) -> String {
    let family: ref<CLTFamily>;
    let tier: Int32;
    if !this.m_covered || !this.Find(id, family, tier) {
      return "";
    }
    return CLTPlanner.RowNote(family.made, family.need, this.m_rate, family.firstTier, tier);
  }
}
