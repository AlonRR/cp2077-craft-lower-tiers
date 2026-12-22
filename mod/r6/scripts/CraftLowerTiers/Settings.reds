module CraftLowerTiers

@if(ModuleExists("ModSettingsModule"))
import ModSettingsModule.*

// Mod Settings is optional: without it the rate stays at 10.
public class CLTSettings extends ScriptableSystem {

  @runtimeProperty("ModSettings.mod", "Craft from Lower Tiers")
  @runtimeProperty("ModSettings.displayName", "Lower-tier components for 1 higher")
  @runtimeProperty("ModSettings.description", "How many components of one tier make 1 component of the next tier when a craft or upgrade is short.")
  @runtimeProperty("ModSettings.min", "1")
  @runtimeProperty("ModSettings.max", "50")
  @runtimeProperty("ModSettings.step", "1")
  public let lowerForOneHigher: Int32 = 10;

  private func OnAttach() -> Void {
    CLTListenToSettings(this);
  }

  private func OnDetach() -> Void {
    CLTStopListening(this);
  }

  public static func Rate(game: GameInstance) -> Int32 {
    let settings = GameInstance.GetScriptableSystemsContainer(game).Get(n"CraftLowerTiers.CLTSettings") as CLTSettings;
    return IsDefined(settings) ? Max(1, settings.lowerForOneHigher) : 10;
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
