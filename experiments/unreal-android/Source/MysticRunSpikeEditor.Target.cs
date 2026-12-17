using UnrealBuildTool;
public class MysticRunSpikeEditorTarget : TargetRules {
  public MysticRunSpikeEditorTarget(TargetInfo Target) : base(Target) {
    Type = TargetType.Editor;
    DefaultBuildSettings = BuildSettingsVersion.Latest;
    ExtraModuleNames.Add("MysticRunSpike");
  }
}
