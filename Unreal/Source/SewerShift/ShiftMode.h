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

enum class EShiftPage : uint8 { Station, Uniform, Settings, Notes, Run, Pause, Cards, Relic, Won, Lost, Room, Records, Album, Mutation, Cores, Dispatch };
struct FThreat {
    FVector P{}, Start{}, Aim{};
    int Serial=0,ArcCount=0;
    bool Elite=false;
    float Recovery=0,Stride=0,Motion=0;
    int Action=0,Chill=0,Heat=0,DroneHits=0;
    float Shock=0,Ice=0,Wet=0,Stagger=0,Fade=0;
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
    bool Last=false,Focus=false,Power=false;
    TArray<int> Victims;
};
struct FSpark {
    FVector P{},V{};
    FString Mesh;
    float Left=.3f,Life=.3f,Size=.1f;
};
struct FNote {FVector P{};FString Label;float Left=.85f; FLinearColor Tint{};};
struct FMod {int Route=0,Tier=0,Path=0; FString Title,Effect,Id;};
struct FShiftZone { FString Name; FVector P{},D{}; float Life=1,Left=1,Tick=0,Size=1; };
struct FRun {
    TMap<FString,int> Installed;
    TMap<FString,float> Timers;
    TArray<FShiftZone> Fields;
    TArray<int> Triggers,Cores;
    int Contract=0,Seen=0,Elite=0,Waves=0,SalvageXP=0,NextPulse=0;
    float Held=0,Grace=0;
    FVector Depot{},TwinDir{};
    TArray<FThreat> Departing;
    int Has(const TCHAR* Id) const {return Installed.FindRef(Id);}
    float& TimeOf(const TCHAR* Id){return Timers.FindOrAdd(Id);}
    int Pickups=0,Cells=0,Circuit=0,Refilled=0,ShotCount=0;
    float Recoil=0,HurtSide=0,Impact=0,Death=0,Finale=0,Turn=0,StrideRate=0,StrideLength=225,FloorHit=0,LastLoss=0,Ready=0;
    FVector2D ViewLag{};
    FVector FootDir{0,1,0};
    bool Dry=false,Partial=false,Second=false,Pending=false;
    FString Changed;
    FVector P{0,225,0},Velocity{},Aim{1,0,0},DashDir{},Center{};
    float Total=0,ParryLock=0,Rescue=0;
    float HP=100,Max=100,Shield=0,Stance=0,Stun=0,Time=0,Next=1,XP=0,Need=12,Charge=0,Beam=0,Control=0,Dash=0,Inv=0,Dodge=0,Guard=0,Slash=0,Fire=0,Reload=0,Sweet=.6f,Boost=0,Zoom=0,Hit=0,Flash=0,Notice=0,Transition=0,Execute=0,Radius=2150,Outside=0;
    float CD[4]{},MaxCD[4]{8,10,0,88};
    int Phase=0,NextSerial=1;
    int Level=1,Kills=0,Map=0,Round=0,Ammo=18,Cap=18,Element=-1,Super=-1,Mod[12]{},Chain=0;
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
    int BestScore=0,BestRound=0,Games=0,AlbumRoute=0,AlbumOffset=0;
    bool MouseMode=false,RollFilm=false,First=false,Probe=false,Muted=false;
    FString ProbePath;
    FVector2D LastMouse{-1,-1};
    FIntPoint Tile{-999,-999};
    UObject* Asset(const FString& Name,UClass* Type);
    bool ViewArms=false;
    void Wardrobe(int N,bool CloseRig=false);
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
    void Parade(FThreat& E,const FVector& P,float Face,float Tilt);
    void Challenge(FThreat& E,float dt,float Dist,const FVector& Dir);
    void Fire();
    void Skill(int N);
    void Take(float Loss);
    void Hit(FThreat& E,float Damage,int Element=-1,bool Trigger=true);
    void Burst(FVector P,const FString& Name,int Count,float Force);
    void Deal(bool Relic=false);
    void Accept(int N);
    void RollCards();
    void Salvage(float dt);
    void Reward();
    int Socket(int Id) const;
    FMod Core(int Id) const;
    void Install(const FMod& Card);
    TArray<FMod> Album(int Route) const;
    void Event(const TCHAR* Key,FVector P);
    void Effect(const FString& Name,FVector P);
    void Zone(const FString& Name,FVector P,FVector Dir,float Life,float Size=1);
    void Fields(float dt);
    void RenderFields();
    void Refill(bool Perfect);
    void BeginRefill();
    void Arrive();
    void Defeat(bool Won);
    void ArcShock(FThreat& Initial,float Damage,int Count);
    void Save();
    void PhysicsBurst(FVector P,int N);
    void Test(float dt);
    void Film();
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
