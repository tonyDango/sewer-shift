#include "ShiftMode.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/PoseableMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/AudioComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/World.h"
#include "Engine/Engine.h"
#include "UnrealClient.h"
#include "Sound/SoundWave.h"
#include "Kismet/GameplayStatics.h"
#include "GameFramework/GameUserSettings.h"
#include "Misc/ConfigCacheIni.h"
#include "Misc/Paths.h"
#include "Misc/FileHelper.h"
namespace Shift {
const TCHAR* Maps[]={TEXT("七号泵站"),TEXT("大便古堡"),TEXT("狗屎地狱")};
const TCHAR* Outfits[]={TEXT("original"),TEXT("harbor"),TEXT("relay"),TEXT("rescue"),TEXT("ronin"),TEXT("pilot"),TEXT("polar"),TEXT("noir"),TEXT("diver"),TEXT("rider"),TEXT("signal"),TEXT("festival"),TEXT("regent"),TEXT("frontier"),TEXT("bunny"),TEXT("host")};
const TCHAR* Styles[]={TEXT("原装白衫"),TEXT("海港领航"),TEXT("弧光竞速"),TEXT("烬线救援"),TEXT("雨巷浪人"),TEXT("云顶飞行"),TEXT("极昼勘探"),TEXT("雾灯侦探"),TEXT("深井潜航"),TEXT("黑曜骑手"),TEXT("紫电信使"),TEXT("赤鲤祭"),TEXT("白金司仪"),TEXT("赤峡牛仔"),TEXT("性感兔女郎"),TEXT("风情牛郎")};
const TCHAR* Bosses[]={TEXT("碧潮闸卫"),TEXT("白帆工匠"),TEXT("星穹巡使"),TEXT("钟楼翼侯"),TEXT("绯铜游侠"),TEXT("金砂锻师"),TEXT("曜日统领")};
const TCHAR* Routes[]={TEXT("绿泥抛投"),TEXT("跨渠电极"),TEXT("热洗扇"),TEXT("冻铆针"),TEXT("贯流水枪"),TEXT("换匣"),TEXT("机动"),TEXT("护具"),TEXT("拾取"),TEXT("瞄具"),TEXT("维修浮标"),TEXT("掠影")};
const TCHAR* Relics[]={TEXT("逆卷风暴"),TEXT("潮汐封锁"),TEXT("天穹落雷")};
const TCHAR* Glow[]={TEXT("DropLime"),TEXT("DropSun"),TEXT("DropLava"),TEXT("DropMoon"),TEXT("DropTube")};
}
AShiftMode::AShiftMode(){DefaultPawnClass=nullptr;PlayerControllerClass=AShiftPilot::StaticClass();HUDClass=AShiftHUD::StaticClass();}
AShiftPilot::AShiftPilot(){bAutoManageActiveCameraTarget=false;}
void AShiftPilot::BeginPlay()
{
    Super::BeginPlay();
    if(!IsLocalPlayerController())return;
    Probe=FParse::Value(FCommandLine::Get(),TEXT("ShiftProbe="),ProbePath);
    RollFilm=Probe&&FParse::Param(FCommandLine::Get(),TEXT("StationFilm"));
    if(Probe)FFileHelper::SaveStringToFile(TEXT("start"),*(ProbePath/TEXT("test.txt")));
    if(!Probe){
        GConfig->GetInt(TEXT("Station"),TEXT("BestScore"),BestScore,GGameUserSettingsIni);
    GConfig->GetInt(TEXT("Station"),TEXT("BestRound"),BestRound,GGameUserSettingsIni);
    GConfig->GetInt(TEXT("Station"),TEXT("Games"),Games,GGameUserSettingsIni);
    GConfig->GetInt(TEXT("Station"),TEXT("Uniform"),Skin,GGameUserSettingsIni);
        GConfig->GetFloat(TEXT("Station"),TEXT("Volume"),Volume,GGameUserSettingsIni);
        GConfig->GetFloat(TEXT("Station"),TEXT("Look"),Sensitivity,GGameUserSettingsIni);
    }
    Muted=Probe||FParse::Param(FCommandLine::Get(),TEXT("nosound"));
    Environment();
    Wardrobe(FMath::Clamp(Skin,0,15));
    Enter(EShiftPage::Station);
    View(0);
    Score(TEXT("station"));
    UE_LOG(LogTemp,Display,TEXT("STATION ready %s"),*FPaths::ProjectContentDir());
}
void AShiftPilot::EndPlay(const EEndPlayReason::Type Reason)
{
    if(IsValid(Music))Music->Stop();
    Super::EndPlay(Reason);
}
void AShiftPilot::Save()
{
    if(Probe)return;
    GConfig->SetInt(TEXT("Station"),TEXT("BestScore"),BestScore,GGameUserSettingsIni);
    GConfig->SetInt(TEXT("Station"),TEXT("BestRound"),BestRound,GGameUserSettingsIni);
    GConfig->SetInt(TEXT("Station"),TEXT("Games"),Games,GGameUserSettingsIni);
    GConfig->SetInt(TEXT("Station"),TEXT("Uniform"),Skin,GGameUserSettingsIni);
    GConfig->SetFloat(TEXT("Station"),TEXT("Volume"),Volume,GGameUserSettingsIni);
    GConfig->SetFloat(TEXT("Station"),TEXT("Look"),Sensitivity,GGameUserSettingsIni);
    GConfig->Flush(false,GGameUserSettingsIni);
}
void AShiftPilot::Defeat(bool Won){
    Games++;BestScore=FMath::Max(BestScore,R.Kills);
    if(R.Duel)BestRound=FMath::Max(BestRound,R.Round+int(Won));
    Save();Enter(Won?EShiftPage::Won:EShiftPage::Lost);
}
void AShiftPilot::Play(const FString& Name,float Gain,float Rate)
{
    if(Muted||Volume<.01f)return;
    auto* S=Cast<USoundWave>(Asset(TEXT("S_")+Name,USoundWave::StaticClass()));
    if(S)UGameplayStatics::PlaySound2D(this,S,Volume*Gain,Rate);
}
void AShiftPilot::Score(const FString& Name)
{
    if(IsValid(Music))Music->FadeOut(.65,0);
    if(Muted)return;
    auto* S=Cast<USoundWave>(Asset(TEXT("S_")+Name,USoundWave::StaticClass()));
    if(!S)return;
    S->bLooping=true;
    Music=UGameplayStatics::SpawnSound2D(this,S,Volume*.43);
}
void AShiftPilot::Enter(EShiftPage New)
{
    if(New!=EShiftPage::Uniform)Inspect=PortraitZoom=0;
    MouseMode=false;
    Page=New;Selected=0;Hover=-1;Since=0;Chosen=-1;
    if(Probe)return;
    bShowMouseCursor=Page!=EShiftPage::Run;
    if(bShowMouseCursor){
        FInputModeGameAndUI M;M.SetHideCursorDuringCapture(false);M.SetLockMouseToViewportBehavior(EMouseLockMode::DoNotLock);
        SetInputMode(M);
    }else{
        FInputModeGameOnly M;M.SetConsumeCaptureMouseDown(true);SetInputMode(M);
    }
}
void AShiftPilot::Wardrobe(int N,bool CloseRig)
{
    ViewArms=CloseRig;
    Index=N;
    Spin=0;
    if(!Suit){
        Suit=NewObject<UPoseableMeshComponent>(Body);
        Suit->SetupAttachment(Body->GetRootComponent());Suit->SetCollisionEnabled(ECollisionEnabled::NoCollision);Suit->RegisterComponent();
        Head=NewObject<UStaticMeshComponent>(Body);Head->SetupAttachment(Body->GetRootComponent());
        Head->SetCollisionEnabled(ECollisionEnabled::NoCollision);Head->RegisterComponent();
    }
    auto* Mesh=Cast<USkeletalMesh>(Asset(CloseRig?FString(TEXT("Keeper_Grip")):FString(TEXT("Keeper_"))+Shift::Outfits[N],USkeletalMesh::StaticClass()));
    Suit->SetSkinnedAssetAndUpdate(Mesh,true);
    Suit->SetBoundsScale(CloseRig?5.f:1.7f);
    Suit->SetVisibility(true);
    const bool Cap=N!=0&&N!=8&&N!=9&&N!=14&&N!=15;
    Head->SetStaticMesh(Cast<UStaticMesh>(Asset(Cap?TEXT("HeadCap"):TEXT("HeadFree"),UStaticMesh::StaticClass())));
    Head->SetRelativeLocation(FVector(0,-2.2,209.4));
    Body->SetActorScale3D(FVector(.74));
    for(int b=0;b<Suit->GetNumBones();++b)Suit->ResetBoneTransformByName(Suit->GetBoneName(b));
    RestPose.Empty();
    for(int i=0;i<Suit->GetNumBones();i++){
        const FName Name=Suit->GetBoneName(i);
        FTransform T=Suit->GetBoneTransformByName(Name,EBoneSpaces::ComponentSpace);
        RestPose.Add(Name,T);
        if(Probe&&i<15)UE_LOG(LogTemp,Display,TEXT("Keeper bone %s  %s"),*Name.ToString(),*T.GetLocation().ToString());
    }
}
void AShiftPilot::View(float dt)
{
    const bool Show=Page==EShiftPage::Dispatch||Page==EShiftPage::Records||Page==EShiftPage::Station||Page==EShiftPage::Uniform||Page==EShiftPage::Room||((Page==EShiftPage::Settings||Page==EShiftPage::Notes)&&Back==EShiftPage::Station);
    bool Close=Page==EShiftPage::Uniform;
    bool FP=!Show&&First&&R.Execute<=0;
    if(ViewArms!=FP)Wardrobe(Index,FP);
    Body->SetActorHiddenInGame(false);
    Head->SetVisibility(!FP);
    float Rise=.7f*FMath::Sin(Clock*2.36f);
    if(Show){
        Body->SetActorLocationAndRotation(FVector(0,243,0),FRotator(0,94+Spin,0));
        float Offset=FMath::Sin(Clock*.19f)*12;
        Eye=FVector(Close?-506:-391,Close?243:193+Offset,Close?105:152);
        CameraPoint=Close?FVector(0,202,95):FVector(0,170,131);
        Lens->GetCameraComponent()->SetFieldOfView(Close?42:39);
        if(Close){
            PortraitZoom=FMath::FInterpTo(PortraitZoom,Inspect,dt,9.f);
            // Track the dismount arc with a wide two-shot until both feet plant.
            if(!Probe||RollFilm||Sample>=3411){
                float Wide=1-FMath::SmoothStep(1.89f,3.25f,Since);
                float RiseFrame=(Index==13?1.f:Index==9?.58f:.32f)*Wide;
                Eye.X-=229*RiseFrame;
                Eye.Z+=40*RiseFrame;
                CameraPoint.Z+=41*RiseFrame;
                CameraPoint.Y-=27*RiseFrame;
            }
            Eye=FMath::Lerp(Eye,FVector(-157,243,171),PortraitZoom);
            CameraPoint=FMath::Lerp(CameraPoint,FVector(0,222,156),PortraitZoom);
            Lens->GetCameraComponent()->SetFieldOfView(42-6*PortraitZoom);
        }
        Fill->SetWorldLocation(FVector(-135,238,203+Rise));
    }else{
        FVector D=FRotator(Pitch,Yaw,0).Vector();
        FVector Side=FRotator(0,Yaw+90,0).Vector();
        FVector A=R.P+FVector(0,0,155+Rise);
        float Zoom=R.Duel?0:R.Zoom;
        Eye=FP?A+D*1+Side*1:A-D*(265-140*Zoom)+Side*(63-14*Zoom)+FVector(0,0,22);
        if(!FP){
            const FVector Desired=Eye;
            for(int i=1;i<=14;i++){
                FVector Check=FMath::Lerp(A,Desired,i/14.);
                if(Blocked(Check,9)){Eye=FMath::Lerp(A,Desired,(i-1)/14.);break;}
            }
        }
        Eye.Z=FMath::Max(24.,Eye.Z);
        CameraPoint=Eye+D*800;
        Lens->GetCameraComponent()->SetFieldOfView(FP?89-28*Zoom:86-38*Zoom);
        FQuat Base=FRotator(0,Yaw-90,0).Quaternion();
        if(FP)Base=FQuat(Side,-FMath::DegreesToRadians(Pitch))*Base;
        FVector Root=FP?A-Base.RotateVector(FVector(0,0,155)):R.P;
        Body->SetActorLocationAndRotation(Root,Base);
        float Kick=FMath::Sin(PI*FMath::Square(R.Recoil/.21f));
        float Hit=FMath::Sin(R.Hit*PI/.45f);
        FVector Jolts=FVector(0,0,1.28*FMath::Sin(4*PI*Walk)*FMath::Min(R.StrideRate/461,1.f)-R.FloorHit*14)+Side*(Hit*3.5*R.HurtSide)-D*(Kick*2.8+Hit*9);
        Eye+=Jolts;
        CameraPoint+=Jolts+FVector(0,0,8*Kick-16*Hit)+Side*R.HurtSide*Hit*18;
        if(R.Death>0){
            float V=FMath::SmoothStep(0.f,1.5f,R.Death);
            Eye+=Side*V*107-D*98*V+FVector(0,0,87*V);CameraPoint=R.P+FVector(0,0,95-52*V);
        }
        Fill->SetWorldLocation(A-D*63+FVector(0,0,50));
        if(R.Execute>0){
            FVector Target=A+D*100-FVector(0,0,29);
            Eye=Target+Side*(206+R.Execute*32)-D*(R.Execute*190-164)+FVector(0,0,60*R.Execute-73);
            CameraPoint=Target;Lens->GetCameraComponent()->SetFieldOfView(62);
        }
    }
    if(Probe&&!RollFilm&&((Sample>=764&&Sample<=1233)||(Sample>=2527&&Sample<3003))){
        float t=FMath::Clamp((Sample-764)/370.f,0.f,1.f);
        CameraPoint=R.P+FVector(0,0,Sample<827?155:109);
        Eye=R.P+FVector(-191,13,170);
        if(Sample>=827){
            Body->SetActorHiddenInGame(true);
            CameraPoint=R.Enemies[0].P+FVector(0,0,Sample>=963?113:94);
            Eye=CameraPoint+FVector(Sample>=963&&Sample<1099?-498:-397,123,52+52*t);
            Fill->SetWorldLocation(CameraPoint+FVector(-145,75,116));
            Fill->SetIntensity(465);
        }
        Lens->GetCameraComponent()->SetFieldOfView(Sample<827?34:61);
    }
    if(Probe&&!RollFilm&&Sample>=1235&&Sample<=1437){
        // Use the same focal length and key for all three sides of the haircut.
        Eye=R.P+FVector(-191,13,170);
        CameraPoint=R.P+FVector(0,0,155);
        Lens->GetCameraComponent()->SetFieldOfView(34);
    }
    Forward=(CameraPoint-Eye).GetSafeNormal();
    Lens->SetActorLocationAndRotation(Eye,Forward.Rotation());
    if(GetViewTarget()!=Lens)SetViewTarget(Lens);
    Dress();
}
void AShiftPilot::PlayerTick(float dt)
{
    Super::PlayerTick(dt);
    if(!Lens)return;
    dt=RollFilm?1.f/60:FMath::Min(.05f,dt);
    Clock+=dt;Since+=dt;
    if(RollFilm)Film();else if(Probe)Test(dt);else Input(dt);
    if(Page==EShiftPage::Run)Game(dt);
    View(dt);
    Paint();
}
void AShiftPilot::Test(float dt)
{
    Sample++;
    if(Sample==1||Sample%40==0||Sample==3822)FFileHelper::SaveStringToFile(FString::Printf(TEXT("Sample %d Step %d Page %d"),Sample,Step,int(Page)),*(ProbePath/TEXT("test.txt")));
    if(Sample>=140&&(Sample-140)%68==0){
        FScreenshotRequest::RequestScreenshot(ProbePath+FString::Printf(TEXT("/screen%d.png"),Step++),true,false);
        UE_LOG(LogTemp,Display,TEXT("SHIFT QA frame %d, page %d, map %d, targets %d"),Step,int(Page),R.Map,R.Enemies.Num());
    }
    if(Sample==150)Enter(EShiftPage::Uniform);
    if(Sample==220){Wardrobe(7);Spin=46;}
    if(Sample==290){Wardrobe(0);Start(false);R.Enemies[0].P=FVector(818,229,0);}
    if(Sample==360){R.XP=R.Need;}
    if(Sample==426){if(Page==EShiftPage::Cards){Choose(0);Choose(3);}R.Map=1;R.Enemies.Reset();Rebuild(Tile);R.Time=239.99;}
    if(Sample==494){R.Map=2;R.Enemies.Reset();Rebuild(Tile);Spawn(true);}
    if(Sample==562){Start(true);R.Enemies[0].Wind=R.Enemies[0].Lead=1.5;}
    if(Sample==630){Enter(EShiftPage::Settings);Back=EShiftPage::Pause;}
    if(Sample==698){Enter(EShiftPage::Notes);}
    if(Sample==764){R.Duel=false;Wardrobe(0);Enter(EShiftPage::Uniform);R.P=FVector(0,243,0);}
    if(Sample>=827&&Sample<1235&&(Sample-827)%68==0){
        R.Enemies.Reset();Enter(EShiftPage::Pause);Back=Page;
        FThreat E;E.Kind=(Sample-827)/68;E.Size=E.Kind<2?1.45f:1.22f;E.P=FVector(24,243,0);
        R.Enemies.Add(E);
        R.P=FVector(-168,243,0);
    }
    if(Sample==1235){
        Wardrobe(0);Enter(EShiftPage::Uniform);R.P=FVector(0,243,0);
        Fill->SetIntensity(265);Spin=47;
    }
    if(Sample==1303)Spin=91;
    if(Sample==1371)Spin=143;
    if(Sample>=1439&&Sample<2526&&(Sample-1439)%68==0){
        Wardrobe((Sample-1439)/68);Spin=16;
        Inspect=.53f;
    }
    if(Sample>=2527&&Sample<3003&&(Sample-2527)%68==0){
        R.Enemies.Reset();R.Duel=true;R.Round=(Sample-2527)/68;Enter(EShiftPage::Pause);Back=Page;
        FThreat E;E.Boss=true;E.Size=1.12;E.P=FVector(24,243,0);R.Enemies.Add(E);
        R.P=FVector(-168,243,0);
    }
    if(Sample==3003){Wardrobe(0);Start(false);R.Enemies.SetNum(1);R.Enemies[0].P=R.P+FVector(562,12,0);R.Enemies[0].Rest=10;R.Next=15;First=true;}
    if(Sample==3071){R.Reload=.49;Page=EShiftPage::Pause;}
    if(Sample==3139){First=false;R.HP=23;R.Hit=.29;R.HurtSide=1;R.Reload=0;R.Enemies[0].Flash=.09;Effect(TEXT("gel"),R.Enemies[0].P);}
    if(Sample==3207){R.Element=2;R.Upgraded=true;R.Beam=5;R.Mod[2]=5;R.HP=100;R.Hit=0;}
    if(Sample==3275){R.Beam=0;Enter(EShiftPage::Album);}
    if(Sample==3343){R.Changed=TEXT("FX");Enter(EShiftPage::Mutation);}
    if(Sample==3411){R=FRun();Enter(EShiftPage::Uniform);Wardrobe(7);}
    if(Sample==3479){Wardrobe(13);Since=0;}
    if(Sample==3550)Enter(EShiftPage::Dispatch);
    if(Sample==3618){Start(false);Reward();}
    if(Sample==3686){Start(false);R.Time=20;R.Enemies.Reset();R.Next=99;}
    if(Sample==3754){R.Cores={0,1,2,3,4,5};Enter(EShiftPage::Pause);}
    if(Sample==3822){VerifyCombat();FPlatformMisc::RequestExit(false);}
}

void AShiftPilot::VerifyCombat()
{
    FString Report;
    int Failed=0;
    auto Verify=[&](bool Passed,const TCHAR* What){
        if(!Passed)Failed++;
        Report+=(Passed?FString(TEXT("OK ")):FString(TEXT("FAIL ")))+What+TEXT("\n");
    };
    Start(false);
    R.Enemies.SetNum(1);R.Enemies[0].P=R.P+FVector(579,0,0);R.Enemies[0].HP=R.Enemies[0].Max=115;
    R.Next=5;
    Eye=R.P+FVector(-200,0,154);R.Aim=FRotator(-5,0,0).Vector();
    Fire();
    for(int i=0;i<33;i++)Game(1.f/90);
    Verify(R.Ammo==17&&R.Enemies[0].HP<115&&R.Shots.IsEmpty(),TEXT("ballistic hit"));
    R.Ammo=1;Fire();Verify(R.Reload>0&&R.Sweet>=.18&&R.Sweet<=.8,TEXT("random reload"));
    for(int i=0;i<100;i++)Game(1.f/60);
    Verify(R.Ammo==R.Cap&&R.Reload==0,TEXT("automatic refill"));
    Deal();Choose(1);Verify(Page==EShiftPage::Cards&&Chosen==1,TEXT("selection holds"));
    Choose(3);Verify(Page==EShiftPage::Run,TEXT("confirm resumes"));
    R.Enemies.Reset();R.Time=240;Game(.01);Verify(R.Night&&R.Enemies.Num()&&R.Enemies[0].Boss,TEXT("night boss"));
    if(R.Enemies.Num()){
        Hit(R.Enemies[0],100000);
        Game(.01);for(int k=0;k<84;k++)Game(1.f/60);Verify(Page==EShiftPage::Relic,TEXT("boss reward"));
        if(Page==EShiftPage::Relic){Choose(0);Choose(3);}
        for(int i=0;i<190;i++)Game(1.f/60);
        Verify(R.Map==1&&R.Time<1&&R.Super==0,TEXT("world transition"));
    }
    Start(true);
    if(!R.Enemies.IsEmpty()){
        auto& E=R.Enemies[0];E.P=R.P+FVector(151,0,0);
        E.Rest=0;E.Wind=.045;E.Lead=.77;E.Aim=FVector(-1,0,0);R.Guard=.2;
        Think(E,.05);
        Verify(E.Stance>0&&R.HP==R.Max,TEXT("parry"));
        E.Stance=100;Think(E,.025);Fire();
        Verify(E.HP<=0&&R.Execute>0,TEXT("execution"));
    }
    Start(false);
    int Size=0,Nodes=0;
    for(int k=0;k<12;k++)Size+=Album(k).Num();
    Verify(Size==270,TEXT("complete original workshop catalogue"));
    for(int k=0;k<5;k++){
        R=FRun();R.Element=k;R.Level=14;R.Next=100;
        for(auto& Item:Album(k))if(Item.Id.Contains(TEXT(":"))){Install(Item);Nodes++;}
        Verify(R.Upgraded&&R.Triggers.Num()==15,TEXT("fifth part mutates X"));
        Enter(EShiftPage::Run);Spawn(false);R.Enemies.Last().P=R.P+FVector(210,0,0);
        for(auto Cue:{TEXT("evade"),TEXT("e"),TEXT("q"),TEXT("turn"),TEXT("reload"),TEXT("empty"),TEXT("scope"),TEXT("last"),TEXT("hurt"),TEXT("low"),TEXT("close"),TEXT("far"),TEXT("pick"),TEXT("x")}){
            R.Charge=100;R.Ammo=18;Event(Cue,R.P);
        }
        Skill(2);for(int n=0;n<28;n++)Game(1.f/60);
        Verify(!R.Fields.IsEmpty()&&R.Beam>0,TEXT("mutated skill and branch triggers"));
    }
    R=FRun();
    for(int k=5;k<12;k++)for(auto& Item:Album(k))if(Item.Id.Contains(TEXT(":"))){Install(Item);Nodes++;}
    Verify(Nodes==180,TEXT("180 event recipes"));
    Start(false);R.Time=20.1;R.Next=200;Salvage(.05);R.P=R.Depot;
    for(int i=0;i<185&&Page==EShiftPage::Run;i++)Salvage(.05);
    Verify(Page==EShiftPage::Cores&&R.Cards.Num()==3,TEXT("defend depot reward"));
    Choose(0);Choose(3);
    Verify(R.Cores.Num()==1,TEXT("equip pump core"));
    R.Cores.AddUnique(0);R.Installed.Add(TEXT("R0"),3);
    Verify(Socket(0)==1,TEXT("rank does not fake resonance"));
    R.Installed.Add(TEXT("RB"),1);Verify(Socket(0)==2,TEXT("two distinct parts resonate"));
    R.Time=126;Salvage(.02);Verify(R.Contract==2&&R.Enemies.Last().Elite,TEXT("bounty elite"));
    R.Enemies.Last().HP=0;Game(.01);
    Verify(Page==EShiftPage::Cores,TEXT("bounty payout"));
    bool Unique=true;Start(false);R.Level=25;
    for(int n=0;n<64;n++){
        Deal();TSet<int> Seen;
        for(auto& M:R.Cards){
            Unique&=!Seen.Contains(M.Route)&&(R.Element<0||M.Route>=5||M.Route==R.Element)&&M.Id!=TEXT("supply_med");
            Seen.Add(M.Route);
        }
        if(R.Cards.Num()){Choose(0);Choose(3);if(Page==EShiftPage::Mutation)Choose(0);}
    }
    Verify(Unique,TEXT("route exclusivity and supply filters"));
    Start(false);Take(17);Verify(R.HP==83&&R.Hit>0,TEXT("player hit"));
    R.Inv=0;Take(500);Game(.01);Verify(R.Death>0&&Page==EShiftPage::Run,TEXT("death animation before result"));
    for(int n=0;n<101;n++)Game(1.f/60);
    Verify(Page==EShiftPage::Lost,TEXT("results after fall"));
    Report+=FString::Printf(TEXT("failures=%d"),Failed);
    FFileHelper::SaveStringToFile(Report,*(ProbePath/TEXT("gameplay.txt")));
}

void AShiftPilot::Film(){
    const int Frame=++Sample-95;
    if(Frame==-90||Frame==300){
        First=Frame<0;Wardrobe(0);Start(false);
        R.Next=100;R.Notice=0;R.Enemies.Reset();Pitch=First?-4.f:-6.f;
        for(int i=0;i<4;i++){
            FThreat E;E.Serial=20+i;E.Rest=100;E.Speed=0;E.Kind=i%2;
            E.P=R.P+FVector(First?981+i*345:1480+i*132,i?((i%2)?184:-174):0,0);E.HP=E.Max=97;
            R.Enemies.Add(E);
        }
    }
    if(Frame>=0&&Frame<600){
        R.Aim=FRotator(Pitch,Yaw,0).Vector();
        R.Velocity=FVector(Frame<58?211:Frame>=300&&Frame<419?437:0,0,0);
        if(Frame==56||Frame==82||Frame==108||Frame==253||Frame==280||Frame==432||Frame==458||Frame==484)Fire();
        if(Frame==132||Frame==497)BeginRefill();
        if(Frame==381){R.HP=41;Take(13);}
        if(Frame==561)R.HP=R.Max;
    }
    if(Frame==600){First=false;R=FRun();Enter(EShiftPage::Uniform);Wardrobe(7);}
    if(Frame==780){Enter(EShiftPage::Uniform);Wardrobe(13);}
    const bool Fast=FParse::Param(FCommandLine::Get(),TEXT("StationQuick"));
    if(Frame>=0&&Frame<960&&(!Fast||Frame%10==0))FScreenshotRequest::RequestScreenshot(ProbePath+FString::Printf(TEXT("/screen%d.png"),Frame),true,false);
    if(Frame>=961||(Fast&&Frame==289))FPlatformMisc::RequestExit(false);
}
