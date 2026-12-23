module CraftLowerTiers

// One component family: its stock, what the recipe needs of it, and the plan.
public class CLTFamily {
  public let ids: array<TweakDBID>;
  public let firstTier: Int32;
  public let have: array<Int32>;
  public let need: array<Int32>;
  public let base: array<Int32>;  // need, before any perk's discount
  public let total: array<Int32>;  // need, for the planned number of crafts
  public let made: array<Int32>;

  public static func Create(ids: array<TweakDBID>, firstTier: Int32) -> ref<CLTFamily> {
    let self = new CLTFamily();
    self.ids = ids;
    self.firstTier = firstTier;
    ArrayResize(self.have, ArraySize(ids));
    ArrayResize(self.need, ArraySize(ids));
    ArrayResize(self.base, ArraySize(ids));
    return self;
  }
}

// One ingredient tile: what the game shows in it, and what the plan adds.
public class CLTTile {
  public let data: IngredientData;
  public let gain: Int32;      // how many the plan makes
  public let feedsNext: Bool;  // the tier above is made from it
}

// A whole recipe against the player's inventory. Planned over all its ingredients at once and all or nothing: when any
// ingredient cannot be covered, nothing is converted.
public class CLTRecipe {
  private let m_owner: wref<GameObject>;
  private let m_rate: Int32;
  private let m_families: array<ref<CLTFamily>>;
  private let m_others: array<IngredientData>;  // weapons, clothing and anything else no family covers
  private let m_covered: Bool;
  private let m_amount: Int32;

  // amount: how many crafts to plan for.
  public static func Plan(owner: wref<GameObject>, const cost: script_ref<array<IngredientData>>, amount: Int32) -> ref<CLTRecipe> {
    let self = new CLTRecipe();
    self.m_owner = owner;
    self.m_amount = amount;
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
        family.base[tier] += Deref(cost)[i].baseQuantity;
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

  // The whole cost as ingredient tiles: every component the plan asks for, tier by tier, then the rest of the recipe.
  // Quantities are for all the planned crafts. Empty when nothing has to be made.
  public func Tiles(rising: Bool) -> array<ref<CLTTile>> {
    let tiles: array<ref<CLTTile>>;
    let asked: array<Int32>;
    let makes: Bool = false;
    if !this.m_covered {
      return tiles;
    }
    for family in this.m_families {
      makes = makes || CLTPlanner.MakesAnything(family.made);
      asked = CLTPlanner.Asked(family.made, family.total, this.m_rate);
      for tier in CLTPlanner.Shown(asked, rising) {
        ArrayPush(tiles, this.Tile(family, tier, asked[tier]));
      }
    }
    for other in this.m_others {
      ArrayPush(tiles, this.OtherTile(other));
    }
    if !makes {
      ArrayClear(tiles);
    }
    return tiles;
  }

  private func Tile(family: ref<CLTFamily>, tier: Int32, asked: Int32) -> ref<CLTTile> {
    let tile = new CLTTile();
    tile.data.id = TweakDBInterface.GetItemRecord(family.ids[tier]);
    tile.data.quantity = asked;
    tile.data.baseQuantity = asked;
    if asked == family.total[tier] {
      // Only the recipe asks for it, so its hover text can still show a perk's discount.
      tile.data.baseQuantity = CLTPlanner.Scale(family.base[tier], this.m_amount);
    }
    tile.data.inventoryQuantity = family.have[tier];
    tile.gain = family.made[tier];
    tile.feedsNext = tier + 1 < ArraySize(family.made) && family.made[tier + 1] > 0;
    return tile;
  }

  private func OtherTile(other: IngredientData) -> ref<CLTTile> {
    let tile = new CLTTile();
    tile.data = other;
    tile.data.quantity = CLTPlanner.Scale(other.quantity, this.m_amount);
    tile.data.baseQuantity = CLTPlanner.Scale(other.baseQuantity, this.m_amount);
    return tile;
  }
}
