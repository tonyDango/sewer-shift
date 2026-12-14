using UnrealBuildTool;
public class SewerShiftTarget : TargetRules
{
    public SewerShiftTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("SewerShift");
    }
}
