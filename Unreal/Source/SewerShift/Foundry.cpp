#include "ShiftMode.h"
#include "Engine/World.h"
#include "Materials/MaterialInterface.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"

UObject* AShiftPilot::Asset(const FString& Key,UClass* Type)
{
    if(auto* Cached=Library.Find(Key)) return Cached->Get();
    UObject* Item=StaticLoadObject(Type,nullptr,*(TEXT("/Game/Generated/")+Key+TEXT(".")+Key));
    Library.Add(Key,Item);
    return Item;
}
static AActor* Root(UWorld* W)
{
    auto* A=W->SpawnActor<AActor>();
    auto* C=NewObject<USceneComponent>(A);
    C->SetMobility(EComponentMobility::Movable);
    A->SetRootComponent(C);C->RegisterComponent();
    return A;
}
void AShiftPilot::Piece(const FString& Name,FVector P,FVector S,FRotator Rot,bool Fixed)
{
    auto& Batch=Fixed?Stage:Moving;
    auto*& Mesh=Batch.FindOrAdd(Name);
    if(!Mesh){
        AActor* A=Fixed?Hall:Scene;
        Mesh=NewObject<UInstancedStaticMeshComponent>(A);
        Mesh->SetupAttachment(A->GetRootComponent());
        Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Mesh->SetCanEverAffectNavigation(false);
        Mesh->SetStaticMesh(Cast<UStaticMesh>(Asset(Name,UStaticMesh::StaticClass())));
        // Resolve by the FBX slot name as well on builds where the editor
        // substituted WorldGridMaterial while importing in a headless session.
        auto Slots=Mesh->GetMaterialSlotNames();
        for(int32 i=0;i<Slots.Num();++i){
            FString Label=Slots[i].ToString();Label.RemoveFromStart(TEXT("M_"));
            auto* Surface=Cast<UMaterialInterface>(Asset(TEXT("M_")+Label,UMaterialInterface::StaticClass()));
            if(Surface)Mesh->SetMaterial(i,Surface);
        }
        Mesh->SetCastShadow(Fixed||Name.StartsWith(TEXT("Creature")));
        Mesh->RegisterComponent();
    }
    FTransform Transform(Rot,P,S);
    if(Fixed) Mesh->AddInstance(Transform);
    else Frames.FindOrAdd(Name).Add(Transform);
}
void AShiftPilot::Line(const FString& Name,FVector A,FVector B,float Width)
{
    Piece(Name,(A+B)*.5,FVector(Width,Width,FVector::Distance(A,B)/100.),FRotationMatrix::MakeFromZ(B-A).Rotator());
}
static UPointLightComponent* Lamp(AActor* A,FVector P,FLinearColor Col,float Intensity,float Radius,bool Shadow=false)
{
    auto* L=NewObject<UPointLightComponent>(A);
    L->SetupAttachment(A->GetRootComponent());
    L->SetRelativeLocation(P);L->SetCastShadows(Shadow);
    L->SetIntensityUnits(ELightUnits::Candelas);L->SetLightColor(Col);
    L->SetIntensity(Intensity);L->SetAttenuationRadius(Radius);L->SetSourceRadius(22);
    L->SetVolumetricScatteringIntensity(.52f);L->RegisterComponent();
    return L;
}
void AShiftPilot::Environment()
{
    UWorld* W=GetWorld();
    Scene=Root(W);Body=Root(W);
    Lens=W->SpawnActor<ACameraActor>();
    SetViewTarget(Lens);
    auto* C=Lens->GetCameraComponent();
    C->bConstrainAspectRatio=false;
    auto& PP=C->PostProcessSettings;
    PP.bOverride_AutoExposureMinBrightness=PP.bOverride_AutoExposureMaxBrightness=1;
    PP.AutoExposureMinBrightness=PP.AutoExposureMaxBrightness=6.15f;
    PP.bOverride_AutoExposureBias=1;PP.AutoExposureBias=.2f;
    PP.bOverride_BloomIntensity=1;PP.BloomIntensity=.34f;
    PP.bOverride_VignetteIntensity=1;PP.VignetteIntensity=.39f;
    PP.bOverride_ColorContrast=1;PP.ColorContrast=FVector4(1.05,1.04,1.03,1.);
    auto* Sun=W->SpawnActor<ADirectionalLight>();
    auto* D=CastChecked<UDirectionalLightComponent>(Sun->GetLightComponent());
    Daylight=D;
    D->SetMobility(EComponentMobility::Movable);
    D->SetIntensity(1520);D->SetLightColor(FLinearColor(1,.69,.41));
    D->SetAtmosphereSunLight(true);D->SetVolumetricScatteringIntensity(.73f);
    Sun->SetActorRotation(FRotator(-56,116,0));
    auto* Air=NewObject<USkyAtmosphereComponent>(Scene);
    Air->SetupAttachment(Scene->GetRootComponent());Air->RegisterComponent();
    auto* Sky=W->SpawnActor<ASkyLight>()->GetLightComponent();
    Sky->SetMobility(EComponentMobility::Movable);
    Sky->SetRealTimeCapture(true);Sky->SetIntensity(.38);
    auto* Fog=W->SpawnActor<AExponentialHeightFog>()->GetComponent();
    Mist=Fog;
    Fog->SetMobility(EComponentMobility::Movable);
    Fog->SetFogDensity(.031);Fog->SetFogHeightFalloff(.27);
    Fog->SetFogInscatteringColor(FLinearColor(.012,.045,.062));
    Fog->SetVolumetricFog(true);Fog->SetVolumetricFogExtinctionScale(1.5);
    Fog->SetVolumetricFogDistance(9000);

    Fill=Lamp(Scene,FVector(10,260,215),FLinearColor(1,.79,.61),265,570);
    Fill->SetSourceRadius(58);
    Fill->SetSoftSourceRadius(39);
    Flashlight=Lamp(Scene,FVector(0,0,110),FLinearColor(.17,.9,1),0,510);
    auto* Plane=NewObject<UStaticMeshComponent>(Scene);
    Plane->SetupAttachment(Scene->GetRootComponent());
    Plane->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")));
    Plane->SetWorldScale3D(FVector(20000,20000,.5));
    Plane->SetRelativeLocation(FVector(0,0,-26));
    Plane->SetCollisionProfileName(TEXT("BlockAll"));
    Plane->SetHiddenInGame(true);Plane->SetCastShadow(false);Plane->RegisterComponent();
    Rebuild(FIntPoint::ZeroValue);
}
void AShiftPilot::Rebuild(FIntPoint Cell)
{
    Tile=Cell;
    if(Hall) Hall->Destroy();
    Hall=Root(GetWorld());Stage.Empty();
    const int Biome=R.Map;
    Daylight->SetIntensity(Biome==0?1210:Biome==1?650:380);
    Daylight->SetLightColor(Biome==0?FLinearColor(1,.73,.44):Biome==1?FLinearColor(.25,.51,1):FLinearColor(1,.113,.032));
    Mist->SetFogDensity(Biome==0?.035:Biome==1?.064:.091);
    Mist->SetFogInscatteringColor(Biome==0?FLinearColor(.012,.045,.062):Biome==1?FLinearColor(.013,.028,.08):FLinearColor(.2,.021,.002));
    if(Biome==0)Lamp(Hall,FVector(-150,334,143),FLinearColor(.52,.76,1),426,486);
    if(Biome==2){
        for(int a=0;a<60;a++){
            double angle=UE_TWO_PI*a/60;
            double x=Cell.X*800+FMath::Cos(angle)*3860,y=Cell.Y*1600+FMath::Sin(angle)*3860;
            Piece(TEXT("Basalt"),FVector(x,y,-105),FVector(4.2,5.2,6.+(a%6)),FRotator(0,a*41,0),true);
        }
        Piece(TEXT("BlockAsh"),FVector(Cell.X*800,Cell.Y*1600,2470),FVector(110,110,6),FRotator::ZeroRotator,true);
    }
    auto Add=[this](const TCHAR* Key,double X,double Y,double Z,FVector Scale=FVector(1),float YawOffset=0.f){
        Piece(Key,FVector(X,Y,Z),Scale,FRotator(0,90+YawOffset,0),true);
    };
    for(int i=Cell.X-7;i<=Cell.X+7;i++) for(int j=Cell.Y-2;j<=Cell.Y+2;j++){
        double X=i*800.,Y=j*1600.;
        int Hash=FMath::Abs((i*127+j*79)%37);
        bool Close=FMath::Abs(i-Cell.X)<=3&&FMath::Abs(j-Cell.Y)<=1;
        bool Lane=j%2==0;
        if(FMath::Abs(i-Cell.X)==7&&Biome!=2){
            Add(TEXT("BlockBrick"),X,Y,840,FVector(16,1,17));
            Add(TEXT("Windows"),X+(i>Cell.X?-56:56),Y,0);
        }
        if(Biome==0){
            if(!Lane){Add(TEXT("Paving"),X,Y-400,0);Add(TEXT("Paving"),X,Y+400,0);}
            else for(int s:{-1,1})Add(TEXT("Paving"),X,Y+s*450,0,FVector(.875,1,1));
            if(Lane){
                Add(TEXT("Sluice"),X,Y,0);
                for(int s:{-1,1}){
                    Add(TEXT("Drain"),X,Y+s*124,2);Add(TEXT("Stripe"),X,Y+s*171,1);
                }
            }
            Add(TEXT("Arch"),X,Y,0);Add(TEXT("Vault"),X,Y,0);
            Add(TEXT("Pier"),X,Y+782,0);
            Add(TEXT("Gallery"),X,Y+652,0);
            if(Close){
                Add(TEXT("Washup"),X,Y+(Lane?145:522),0,FVector(1,1,1),Hash%2?180:0);
                if(Hash%3!=1)Add(TEXT("Hoses"),X,Y+(Hash%2?-562:590),0,FVector(1,1,1),Hash%2?180:0);
                if(Hash%4<2)Add(TEXT("Cover"),X-74,Y+264+Hash*5,0,FVector(1,1,1),Hash*23);
                if(Hash%3!=2)Add(TEXT("Basket"),X,Y+(Hash%2?-377:371),0);
            }
            if(Lane)Add(TEXT("Gallery"),X,Y-652,0);
            if((i+2*j+5)%5==2){
                auto Key=Lane?TEXT("PlateSign"):TEXT("PlateWay");
                Add(Key,X-73,Y,439);
                Add(Key,X-74,Y,439,FVector(.999),180);
            }
            if(Lane&&i%5==2&&Close)Lamp(Hall,FVector(X-132,Y,526),FLinearColor(.54,.85,1),680,465);
            if(Hash%4!=2){
                Add(TEXT("PlateAlert"),X-126,Y+781,271,FVector(.38));
                if(Hash%3)Add(TEXT("Motor"),X+273,Y+650,0,FVector(1),43);
                else Add(TEXT("Cabinet"),X+126,Y+730,0,FVector(1),90);
            }
            if(!Lane&&i%4!=2&&i%4!=-2){
                Add(TEXT("Windows"),X,Y+36,0,FVector(1),90);
                Add(TEXT("Windows"),X,Y-36,0,FVector(1),90);
                Add(TEXT("BlockBrick"),X,Y,384,FVector(.65,7.98,7.7));
                for(int s:{-1,1})Add(TEXT("BlockTile"),X,Y+36*s,131,FVector(.11,8,2.62));
            }
            for(int s:{-1,1}){
                const bool Warm=(s==1)==Lane;
                Add(Warm?TEXT("LuminaireSun"):TEXT("LuminaireTube"),X,Y+s*584,431);
                if(Close)Lamp(Hall,FVector(X,Y+s*583,398),Warm?FLinearColor(1,.37,.087):FLinearColor(.11,.77,1),1150,940);
            }
        } else if(Biome==1) {
            for(int s:{-1,1})Add(TEXT("BlockStone"),X,Y+400*s,-23,FVector(7.99,7.99,.46));
            Add(TEXT("Arch"),X,Y,0,FVector(1,1,1.82));
            Add(TEXT("Pier"),X,Y+782,0,FVector(1,1,1.82));
            if(!Lane&&Hash%3){
                Add(TEXT("BlockBrick"),X,Y,706,FVector(.62,8,14.12));
                for(int s:{-1,1}) Add(TEXT("Lancet"),X,Y+s*39,281,FVector(1.24),90*s);
            }
            if(i%3!=0)Add(TEXT("Vault"),X,Y,0,FVector(1,1,1.82));
            if(j%2==0&&i%4==1)Add(TEXT("Lancet"),X,Y,0,FVector(.95,.95,1.3));
            if(!Hash)Add(TEXT("PlateCastle"),X,Y,616);
            for(int s:{-1,1}){
                if(Close)Add(TEXT("Vigil"),X+128,Y+636*s,0,FVector(1,1,1.23),Hash*25);
                Add(TEXT("RodIron"),X,Y+695*s,221,FVector(.12,.12,4.42));
                Add(TEXT("DropSun"),X,Y+695*s,453,FVector(.25,.25,.53));
                if(Close)Lamp(Hall,FVector(X,Y+663*s,462),FLinearColor(1,.32,.085),1220,1090);
            }
        } else {
            for(int s:{-1,1})Add(TEXT("BlockAsh"),X,Y+400*s,-48,FVector(7.72,7.84,.96));
            if(Close)Add(TEXT("Fumarole"),X,Y+561*(Hash%2?-1:1),0,FVector(1),23*Hash);
            Add(TEXT("BlockLava"),X,Y,-16,FVector(16,8,.21));
            if(Close)Lamp(Hall,FVector(X,Y,112),FLinearColor(1,.16,.019),1630,1220);
            if(Hash%3){
                for(int k=0;k<4;k++)Add(TEXT("Basalt"),X+k*52,Y+715+k*34,-12,FVector(.7,.74,.57+((Hash+k)%5)*.48),k*57);
                if(Close)Lamp(Hall,FVector(X+60,Y+606,55),FLinearColor(1,.072,.004),1380,1360);
            }
            if(Hash%2)Piece(TEXT("Basalt"),FVector(X,Y,2200),FVector(3.8,3.1,1.7),FRotator(180,Hash*18,0),true);
        }
    }
}
void AShiftPilot::PhysicsBurst(FVector P,int N)
{
    for(int i=0;i<N;i++){
        auto* A=GetWorld()->SpawnActor<AStaticMeshActor>(P+FMath::VRand()*24,FRotator::ZeroRotator);
        auto* M=A->GetStaticMeshComponent();
        M->SetMobility(EComponentMobility::Movable);
        M->SetStaticMesh(Cast<UStaticMesh>(Asset(FString::Printf(TEXT("Shard%d"),i%5),UStaticMesh::StaticClass())));
        M->SetWorldScale3D(FVector(.19));M->SetCollisionProfileName(TEXT("PhysicsActor"));
        M->SetSimulatePhysics(true);
        M->SetPhysicsLinearVelocity(FMath::VRand()*320+FVector(0,0,380));
        M->SetPhysicsAngularVelocityInDegrees(FMath::VRand()*480);
        A->SetLifeSpan(3.3);
    }
}
