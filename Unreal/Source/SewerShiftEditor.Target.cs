using UnrealBuildTool;
public class SewerShiftEditorTarget : TargetRules
{
    public SewerShiftEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("SewerShift");
    }
}
