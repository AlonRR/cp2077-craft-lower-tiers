module CraftLowerTiers

// The conversion maths, with no game access. tests/reds_subset.py runs this very file under Python, so keep to the subset
// it accepts (it refuses the rest). Every array holds one component family, lowest tier first. rates[i] is how many of tier
// i - 1 make one of tier i, or 0 when nothing does.

public abstract class CLTPlanner {

  // Largest amount the plan works with. Below half of Int32's range, so a sum of two amounts cannot overflow.
  public static func Cap() -> Int32 {
    return 1000000000;
  }

  // quantity * times, or more than Cap() (which no plan covers) when that would overflow.
  public static func Scale(quantity: Int32, times: Int32) -> Int32 {
    if quantity > 0 && times > CLTPlanner.Cap() / quantity {
      return CLTPlanner.Cap() + 1;
    }
    return quantity * times;
  }

  // How many of each tier must be made from the tier below it. Empty when the need cannot be covered.
  // From the top tier down: what is missing there is added, at the rate, to what is needed from the next tier down. So a
  // lower tier the recipe itself needs is never given away.
  public static func Made(have: array<Int32>, need: array<Int32>, rates: array<Int32>) -> array<Int32> {
    let made: array<Int32>;
    let none: array<Int32>;
    let forHigher: Int32 = 0;
    let missing: Int32;
    let i: Int32 = ArraySize(need) - 1;
    ArrayResize(made, ArraySize(need));
    while i >= 0 {
      if need[i] > CLTPlanner.Cap() {
        return none;
      }
      missing = Max(0, need[i] + forHigher - have[i]);
      if missing > 0 && (i == 0 || rates[i] <= 0 || missing > CLTPlanner.Cap() / rates[i]) {
        return none;
      }
      made[i] = missing;
      forHigher = missing * rates[i];
      i -= 1;
    }
    return made;
  }

  // The change to each tier's stock that carries out Made(): positive to give, negative to remove.
  public static func Changes(made: array<Int32>, rates: array<Int32>) -> array<Int32> {
    let changes: array<Int32>;
    let i: Int32 = 0;
    ArrayResize(changes, ArraySize(made));
    while i < ArraySize(made) {
      changes[i] = made[i];
      if i + 1 < ArraySize(made) {
        changes[i] -= made[i + 1] * rates[i + 1];
      }
      i += 1;
    }
    return changes;
  }

  // What each tier must supply in all: the recipe's own need, and what the tier above it is made from.
  public static func Asked(made: array<Int32>, need: array<Int32>, rates: array<Int32>) -> array<Int32> {
    let asked: array<Int32>;
    let i: Int32 = 0;
    ArrayResize(asked, ArraySize(need));
    while i < ArraySize(need) {
      asked[i] = need[i];
      if i + 1 < ArraySize(made) {
        asked[i] += made[i + 1] * rates[i + 1];
      }
      i += 1;
    }
    return asked;
  }

  public static func HasAny(amounts: array<Int32>) -> Bool {
    let i: Int32 = 0;
    while i < ArraySize(amounts) {
      if amounts[i] > 0 {
        return true;
      }
      i += 1;
    }
    return false;
  }

  // The tiers that get a tile, in the order they stand on the screen: lowest first when rising, highest first otherwise.
  public static func Shown(asked: array<Int32>, rising: Bool) -> array<Int32> {
    let tiers: array<Int32>;
    let tier: Int32;
    let i: Int32 = 0;
    while i < ArraySize(asked) {
      tier = i;
      if !rising {
        tier = ArraySize(asked) - 1 - i;
      }
      if asked[tier] > 0 {
        ArrayPush(tiers, tier);
      }
      i += 1;
    }
    return tiers;
  }

  // The most crafts (up to limit) whose whole need can be covered. need is the cost of one craft.
  public static func MaxBatch(have: array<Int32>, need: array<Int32>, rates: array<Int32>, limit: Int32) -> Int32 {
    let scaled: array<Int32>;
    let made: array<Int32>;
    let low: Int32 = 0;
    let high: Int32 = Min(limit, CLTPlanner.Cap());
    let middle: Int32;
    let i: Int32;
    ArrayResize(scaled, ArraySize(need));
    while low < high {
      middle = low + (high - low + 1) / 2;
      i = 0;
      while i < ArraySize(need) {
        scaled[i] = CLTPlanner.Scale(need[i], middle);
        i += 1;
      }
      made = CLTPlanner.Made(have, scaled, rates);
      if ArraySize(made) > 0 {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }

  // What the ingredient row of one tier says; empty when the plan does not touch it. firstTier is the game's number for
  // the family's lowest tier. A tier with no row of its own is explained in the row that uses it.
  public static func RowNote(made: array<Int32>, need: array<Int32>, rates: array<Int32>, firstTier: Int32, row: Int32) -> String {
    let note: String = "";
    let i: Int32 = row - 1;
    if row + 1 < ArraySize(made) && made[row + 1] > 0 {
      note = IntToString(made[row + 1] * rates[row + 1]) + " more go to Tier " + IntToString(firstTier + row + 1);
    }
    if made[row] == 0 {
      return note;
    }
    if NotEquals(note, "") {
      note += "\n";
    }
    note += IntToString(made[row]) + " made from " + IntToString(made[row] * rates[row]) + " Tier " + IntToString(firstTier + i);
    while i > 0 && need[i] == 0 && made[i] > 0 {
      note += " (" + IntToString(made[i]) + " of them from " + IntToString(made[i] * rates[i]) + " Tier " + IntToString(firstTier + i - 1) + ")";
      i -= 1;
    }
    return note;
  }
}
