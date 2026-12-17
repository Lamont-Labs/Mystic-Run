using UnrealBuildTool;
public class MysticRunSpikeTarget : TargetRules {
  public MysticRunSpikeTarget(TargetInfo Target) : base(Target) {
    Type = TargetType.Game;
    if (Target.Platform == UnrealTargetPlatform.Android) ApplyTrimProfile("AndroidLowSpec2021");
    DefaultBuildSettings = BuildSettingsVersion.Latest;
    ExtraModuleNames.Add("MysticRunSpike");
  }
}
