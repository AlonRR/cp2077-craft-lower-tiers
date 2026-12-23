module CraftLowerTiers

@if(ModuleExists("ModSettingsModule"))
import ModSettingsModule.*

// The rate comes from the game (CLTRecipe.GameRate). Mod Settings is optional and only offers to override it. The field was
// lowerForOneHigher until 0.2.1; the new name keeps a value saved then from overriding the game's rate.
public class CLTSettings extends ScriptableSystem {

  @runtimeProperty("ModSettings.mod", "Craft from Lower Tiers")
  @runtimeProperty("ModSettings.displayName", "Own rate (0 = the game's rate)")
  @runtimeProperty("ModSettings.description", "At 0 a missing component costs what it costs to craft in the game. Any other number is how many of one tier make 1 of the next.")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "50")
  @runtimeProperty("ModSettings.step", "1")
  public let fixedRate: Int32 = 0;

  private func OnAttach() -> Void {
    CLTListenToSettings(this);
  }

  private func OnDetach() -> Void {
    CLTStopListening(this);
  }

  // 0 when the game's own rate applies.
  public static func FixedRate(game: GameInstance) -> Int32 {
    let settings = GameInstance.GetScriptableSystemsContainer(game).Get(n"CraftLowerTiers.CLTSettings") as CLTSettings;
    return IsDefined(settings) ? Max(0, settings.fixedRate) : 0;
  }
}

@if(ModuleExists("ModSettingsModule"))
func CLTListenToSettings(settings: ref<CLTSettings>) -> Void {
  ModSettings.RegisterListenerToClass(settings);
}

@if(ModuleExists("ModSettingsModule"))
func CLTStopListening(settings: ref<CLTSettings>) -> Void {
  ModSettings.UnregisterListenerToClass(settings);
}

@if(!ModuleExists("ModSettingsModule"))
func CLTListenToSettings(settings: ref<CLTSettings>) -> Void {}

@if(!ModuleExists("ModSettingsModule"))
func CLTStopListening(settings: ref<CLTSettings>) -> Void {}
