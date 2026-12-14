#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/PlayerController.h"
#include "ShiftMode.generated.h"

class UInstancedStaticMeshComponent;
class UPoseableMeshComponent;
class ACameraActor;
class UAudioComponent;
class UPointLightComponent;

UCLASS()
class AShiftMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AShiftMode();
};

enum class EShiftPage : uint8 { Station, Uniform, Settings, Notes, Run, Pause, Cards, Relic, Won, Lost, Room };
struct FThreat {
    FVector P{}, Start{}, Aim{};
    int Serial=0;
    float HP=60,Max=60,Size=1,Speed=190,Rest=1,Wind=0,Lead=0,Wait=0,Slow=0,Burn=0,Tick=0,Flash=0,Stance=0,Stun=0;
    int Deck=0;
    int Kind=0,Combo=0,Move=0,Bars=1,Mark=-1;
    bool Boss=false,Blue=false;
};
struct FShot {
    FVector P{},V{};
    float Left=3,Damage=8,Size=.22f;
    bool Foe=false;
    int Pierce=0;
    TArray<int> Victims;
};
struct FSpark {
    FVector P{},V{};
    FString Mesh;
    float Left=.3f,Life=.3f,Size=.1f;
};
struct FNote {FVector P{};FString Label;float Left=.85f; FLinearColor Tint{};};
struct FMod {int Route=0,Tier=0,Path=0; FString Title,Effect;};
struct FRun {
    FVector P{0,225,0},Velocity{},Aim{1,0,0},DashDir{},Center{};
    float Total=0,ParryLock=0,Rescue=0;
    float HP=100,Max=100,Shield=0,Stance=0,Stun=0,Time=0,Next=1,XP=0,Need=12,Charge=0,Beam=0,Control=0,Dash=0,Inv=0,Dodge=0,Guard=0,Slash=0,Fire=0,Reload=0,Sweet=.6f,Boost=0,Zoom=0,Hit=0,Flash=0,Notice=0,Transition=0,Execute=0,Radius=2150,Outside=0;
    float CD[4]{},MaxCD[4]{8,10,0,88};
    int Phase=0,NextSerial=1;
    int Level=1,Kills=0,Map=0,Round=0,Ammo=18,Cap=18,Element=-1,Super=-1,Mod[12]{},Branches[12][2]{},Chain=0;
    bool Upgraded=false;
    bool Duel=false,Lock=false,Night=false,Parry=false,Guarding=false,Perfect=false;
    FString Message;
    TArray<FThreat> Enemies;
    TArray<FShot> Shots;
    TArray<FVector> Gems;
    TArray<FSpark> FX;
    TArray<FNote> Notes;
    TArray<FMod> Cards;
};
UCLASS()
class AShiftPilot : public APlayerController
{
    GENERATED_BODY()
public:
    AShiftPilot();
    virtual void BeginPlay() override;
    virtual void PlayerTick(float DeltaSeconds) override;
    virtual void EndPlay(const EEndPlayReason::Type Reason) override;
    EShiftPage Page=EShiftPage::Station, Back=EShiftPage::Station;
    FRun R;
    ACameraActor* Lens=nullptr;
    AActor *Hall=nullptr,*Body=nullptr,*Scene=nullptr;
    UPoseableMeshComponent* Suit=nullptr;
    UStaticMeshComponent* Head=nullptr;
    UAudioComponent* Music=nullptr;
    UPointLightComponent* Flashlight=nullptr;
    UPointLightComponent* Fill=nullptr;
    class UDirectionalLightComponent* Daylight=nullptr;
    class UExponentialHeightFogComponent* Mist=nullptr;
    TMap<FString,UInstancedStaticMeshComponent*> Stage,Moving;
    TMap<FString,TArray<FTransform>> Frames;
    TMap<FName,FTransform> RestPose;
    UPROPERTY() TMap<FString,TObjectPtr<UObject>> Library;
    FVector Eye{},Forward{},CameraPoint{};
    float Clock=0,Pitch=-5,Yaw=0,Spin=0,Inspect=0,PortraitZoom=0,Walk=0,Volume=.52f,Sensitivity=1,Since=0;
    int Skin=0,Selected=0,Hover=-1,Index=0,Chosen=-1,Quality=2,Sample=0,Step=0;
    bool First=false,Probe=false,Muted=false;
    FString ProbePath;
    FVector2D LastMouse{-1,-1};
    FIntPoint Tile{-999,-999};
    UObject* Asset(const FString& Name,UClass* Type);
    void Wardrobe(int N);
    void Dress();
    void View(float dt);
    void Environment();
    void Rebuild(FIntPoint Cell);
    void Piece(const FString& Name,FVector P,FVector S=FVector(1),FRotator Rot=FRotator::ZeroRotator,bool Static=false);
    void Line(const FString& Name,FVector A,FVector B,float Width);
    void Paint();
    bool Blocked(FVector P,float Radius=32) const;
    FVector Slide(FVector P,FVector Delta,float Radius=32) const;
    void Enter(EShiftPage New);
    void Choose(int N);
    void Start(bool Melee);
    void Play(const FString& Name,float Gain=.6f,float Rate=1);
    void Score(const FString& Name);
    void Announce(const FString& Name,float Duration=2);
    void Input(float dt);
    void Game(float dt);
    void Spawn(bool Boss);
    void Think(FThreat& E,float dt);
    void Fire();
    void Skill(int N);
    void Take(float Loss);
    void Hit(FThreat& E,float Damage,int Element=-1,bool Trigger=true);
    void Burst(FVector P,const FString& Name,int Count,float Force);
    void Deal(bool Relic=false);
    void Accept(int N);
    void Save();
    void PhysicsBurst(FVector P,int N);
    void Test(float dt);
    void VerifyCombat();
    bool Down(FKey K) const {return IsInputKeyDown(K);}
    bool Tap(FKey K) const {return WasInputKeyJustPressed(K);}
};
UCLASS()
class AShiftHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
};
namespace Shift {
    extern const TCHAR* Maps[3];
    extern const TCHAR* Outfits[16];
    extern const TCHAR* Styles[16];
    extern const TCHAR* Bosses[7];
    extern const TCHAR* Routes[12];
    extern const TCHAR* Relics[3];
    extern const TCHAR* Glow[5];
}
