using UnrealBuildTool;
public class MysticRunSpike : ModuleRules {
  public MysticRunSpike(ReadOnlyTargetRules Target) : base(Target) {
    PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
    PrivateDependencyModuleNames.AddRange(new []{"Core","CoreUObject","Engine","InputCore","AssetRegistry"});
  }
}
