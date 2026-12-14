using UnrealBuildTool;
public class SewerShift : ModuleRules
{
    public SewerShift(ReadOnlyTargetRules t) : base(t)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new [] { "Core","CoreUObject","Engine","InputCore","PhysicsCore","RenderCore","RHI","Slate","SlateCore","Json","Sockets","Networking" });
    }
}
