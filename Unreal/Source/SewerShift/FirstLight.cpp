#include "ShiftMode.h"
#include "Engine/Engine.h"
#include "GameFramework/GameUserSettings.h"
#include "Components/AudioComponent.h"
#include "Kismet/KismetSystemLibrary.h"

void AShiftPilot::Choose(int N)
{
    using P=EShiftPage;
    Play(TEXT("click"));
    auto Menu=[&](){
        R=FRun();Spin=0;Wardrobe(Skin);Rebuild(FIntPoint::ZeroValue);Enter(P::Station);Score(TEXT("station"));
    };
    switch(Page){
        case P::Station:
            if(!N)Enter(P::Dispatch);
            else if(N==1)Start(true);
            else if(N==2){Wardrobe(Skin);Enter(P::Uniform);Selected=Skin;}
            else if(N<6){Back=Page;Enter(N==3?P::Settings:N==4?P::Records:P::Notes);}
            else if(!Probe)UKismetSystemLibrary::QuitGame(this,this,EQuitPreference::Quit,false);
            break;
        case P::Dispatch:
            if(!N)Start(false);
            else if(N==2)Enter(P::Station);
            else if(!Probe){
                FString Exe=FPaths::ConvertRelativePathToFull(FPaths::Combine(FPlatformProcess::BaseDir(),TEXT("../../../Classic/SewerShift.exe")));
                if(FPaths::FileExists(Exe)){
                    auto GameProcess=FPlatformProcess::CreateProc(*Exe,TEXT("-- --station-lan"),true,false,false,nullptr,0,*FPaths::GetPath(Exe),nullptr);
                    if(GameProcess.IsValid()){
                        FPlatformProcess::CloseProc(GameProcess);
                        UKismetSystemLibrary::QuitGame(this,this,EQuitPreference::Quit,false);break;
                    }
                }
                Announce(TEXT("请完整解压游戏，保留 Classic 文件夹"),4);
            }
            break;
        case P::Uniform:
            if(N<16){Wardrobe(N);Since=0;Selected=N;}
            else{if(N==16){Skin=Index;Save();}Wardrobe(Skin);Enter(P::Station);}
            break;
        case P::Pause:
            if(N==0)Enter(P::Run);
            if(N==1||N==2){Back=Page;Enter(N==1?P::Notes:P::Settings);}
            if(N==3)Start(R.Duel);
            if(N==4)Menu();
            if(N==5){AlbumRoute=FMath::Max(0,R.Element);AlbumOffset=0;Enter(P::Album);}
            break;
        case P::Settings:{
            auto* G=GEngine->GetGameUserSettings();
            if(N==0){Volume=Volume>=.99?0:Volume+.1f;Volume=FMath::Min(Volume,1.f);if(IsValid(Music))Music->SetVolumeMultiplier(Volume*.43);}
            if(N==1)Sensitivity=Sensitivity>=1.98?.5f:Sensitivity+.25f;
            if(N==2){
                Quality=(Quality+1)%4;G->SetOverallScalabilityLevel(Quality);G->ApplyNonResolutionSettings();
            }
            if(N==3)G->SetFullscreenMode(G->GetFullscreenMode()==EWindowMode::Windowed?EWindowMode::WindowedFullscreen:EWindowMode::Windowed);
            if(N==4){
                int Width=G->GetScreenResolution().X;
                G->SetFullscreenMode(EWindowMode::Windowed);
                G->SetScreenResolution(Width<1600?FIntPoint(1600,900):Width<1920?FIntPoint(1920,1080):Width<2560?FIntPoint(2560,1440):FIntPoint(1280,720));
            }
            if(N>=3&&N<=4){G->ApplyResolutionSettings(false);G->ConfirmVideoMode();}
            if(N>=2&&N<=4)G->SaveSettings();
            if(N==5)Enter(Back);
            Save();break;
        }
        case P::Mutation:Enter(P::Run);break;
        case P::Records:case P::Notes:Enter(Back);break;
        case P::Album:
            if(N==14)Enter(P::Pause);
            else if(N<12){AlbumRoute=N;AlbumOffset=0;}
            else AlbumOffset=FMath::Clamp(AlbumOffset+(N==12?-1:1),0,FMath::Max(0,(Album(AlbumRoute).Num()-1)/5));
            break;
        case P::Cores:
            if(N==3){if(R.Cards.IsValidIndex(Chosen)){R.Cores.AddUnique(R.Cards[Chosen].Path);Enter(P::Run);Play(TEXT("water_lock"));}}
            else if(R.Cards.IsValidIndex(N))Chosen=N;
            break;
        case P::Cards:case P::Relic:
            if(N==3){if(R.Cards.IsValidIndex(Chosen))Accept(Chosen);}
            else if(R.Cards.IsValidIndex(N))Chosen=N;
            break;
        case P::Lost:case P::Won:if(!N)Start(R.Duel);else Menu();break;
        default:break;
    }
}
void AShiftPilot::Input(float dt)
{
    using P=EShiftPage;
    if(Page!=P::Run){
        int Count=Page==P::Dispatch?3:Page==P::Uniform?18:(Page==P::Notes||Page==P::Records||Page==P::Mutation)?1:Page==P::Album?15:Page==P::Station?7:Page==P::Pause||Page==P::Settings?6:Page==P::Cards||Page==P::Relic||Page==P::Cores?4:2;
        if(Tap(EKeys::Escape)){
            if(Page==P::Dispatch)Enter(P::Station);
            if(Page==P::Pause)Enter(P::Run);
            else if(Page==P::Uniform)Choose(17);
            else if(Page==P::Records||Page==P::Mutation)Choose(0);
            else if(Page==P::Album)Enter(P::Pause);
            else if(Page==P::Notes||Page==P::Settings)Enter(Back);
            else if(Page==P::Lost||Page==P::Won)Choose(1);
            else if(Page==P::Cards||Page==P::Relic||Page==P::Cores)Chosen=-1;
            return;
        }
        if(Page==P::Uniform){
            Spin+=(Down(EKeys::A)-Down(EKeys::D))*112*dt;
            if(Tap(EKeys::Z))Inspect=Inspect>=.8f?0.f:1.f;
            Inspect=FMath::Clamp(Inspect+GetInputAnalogKeyState(EKeys::MouseWheelAxis)*.19f,0.f,1.f);
        }
        int Delta=(Tap(EKeys::Down)-Tap(EKeys::Up))*(Page==P::Uniform?2:1)+Tap(EKeys::Right)-Tap(EKeys::Left);
        if(Page==P::Album){
            if(Tap(EKeys::MouseScrollUp))Choose(12);
            if(Tap(EKeys::MouseScrollDown))Choose(13);
        }
        if(Delta){MouseMode=false;Selected=(Selected+Delta+Count)%Count;}
        if(Since<.13f)return;
        if(Tap(EKeys::LeftMouseButton)&&Hover>=0)Choose(Hover);
        else if(Tap(EKeys::Enter))Choose(Chosen>=0?3:Selected);
        else if(Page==P::Cards||Page==P::Relic||Page==P::Cores){
            if(Tap(EKeys::One))Choose(0);
            if(Tap(EKeys::Two))Choose(1);
            if(Tap(EKeys::Three))Choose(2);
        }
        return;
    }
    if(R.Death>0||R.Finale>0||R.HP<=0)return;
    if(Tap(EKeys::Escape)||Tap(EKeys::P)){Enter(P::Pause);return;}
    if(R.Transition>0||R.Execute>0)return;
    if(Tap(EKeys::V))First=!First;
    if(Tap(EKeys::MiddleMouseButton)&&R.Duel)R.Lock=!R.Lock;
    float X=0,Y=0;GetInputMouseDelta(X,Y);
    R.ViewLag=FMath::Vector2DInterpTo(R.ViewLag,FVector2D(FMath::Clamp(X*.13f,-3.f,3.f),FMath::Clamp(Y*.13f,-3.f,3.f)),dt,13);
    if(R.Lock&&R.Enemies.Num()){
        auto D=(R.Enemies[0].P+FVector(0,0,104)-R.P-FVector(0,0,154)).Rotation();
        Yaw+=FMath::FindDeltaAngleDegrees(Yaw,float(D.Yaw))*FMath::Min(1.f,dt*20);
        Pitch=FMath::Clamp(float(D.Pitch),-22.f,22.f);
    }else{
        Yaw+=X*Sensitivity*(.154f-.085f*R.Zoom);
        Pitch=FMath::Clamp(Pitch+Y*Sensitivity*(.154f-.085f*R.Zoom),-66.f,64.f);
    }
    R.Aim=FRotator(Pitch,Yaw,0).Vector();
    if(R.Stun>0)return;
    auto Run=FRotator(0,Yaw,0).Vector();
    FVector Wish=Run*(Down(EKeys::W)-Down(EKeys::S))+Run.RotateAngleAxis(90,FVector::UpVector)*(Down(EKeys::D)-Down(EKeys::A));
    bool Guard=Down(EKeys::RightMouseButton);
    R.Guarding=R.Duel&&Guard;
    const float Pace=(463+33*R.Has(TEXT("M0"))+71*(R.TimeOf(TEXT("sprint"))>0))*(Guard?.47+.11*R.Has(TEXT("MA"))+.08*R.Has(TEXT("M0")):1.);
    R.Velocity=FMath::VInterpConstantTo(R.Velocity,Wish.GetSafeNormal()*Pace,dt,Wish.IsNearlyZero()?4400:3200);
    if(!R.Duel&&Guard&&R.TimeOf(TEXT("focus"))>0)R.Zoom=1;
    if(!R.Duel)R.Zoom=Guard?FMath::Min(1.f,R.Zoom+dt*(1.4f+.22f*R.Mod[9])):FMath::Max(0.f,R.Zoom-dt*(R.Has(TEXT("OB"))?1.3:5));
    if(Tap(EKeys::SpaceBar)&&R.P.Z<=1){R.Rescue=518;Play(TEXT("jump"));}
    if(Tap(EKeys::LeftShift)&&R.Dodge<=0){
        R.Dash=.245;R.Inv=.34;R.Perfect=false;R.Dodge=FMath::Max(.54f,1.f-.057f*R.Mod[11]);
        R.DashDir=Wish.IsNearlyZero()?Run:Wish.GetSafeNormal();
        Play(TEXT("dodge"));
    }
    if(R.Duel&&Tap(EKeys::RightMouseButton)&&R.ParryLock<=0){R.Guard=.205;R.ParryLock=.245;}
    if(!R.Duel&&Tap(EKeys::R)){
        if(R.Reload>0){
            float V=1-R.Reload;
            if(V>=R.Sweet&&V<=R.Sweet+.095f)Refill(true);
            else R.Sweet=2;
        }else if(R.Ammo<R.Cap&&R.Beam<=0)BeginRefill();
    }
    if(Tap(EKeys::Q))Skill(0);
    if(Tap(EKeys::E))Skill(1);
    if(Tap(EKeys::X))Skill(2);
    if(Tap(EKeys::C))Skill(3);
    if((Down(EKeys::LeftMouseButton)||Tap(EKeys::LeftMouseButton))&&R.Fire<=0&&R.Reload<=0)Fire();
}
bool AShiftPilot::Blocked(FVector P,float Radius) const
{
    int j=FMath::RoundToInt(P.Y/1600.);
    int i=FMath::RoundToInt(P.X/800.);
    float x=P.X-800*i,y=P.Y-1600*j;
    int h=FMath::Abs((i*127+j*79)%37);
    if(R.Map==2)return h%3&&FMath::Abs(y)>570-Radius&&FMath::Abs(x-70)<139+Radius;
    if(FMath::Abs(y)>689-Radius&&FMath::Abs(x)<101+Radius)return true;
    if(j%2&&FMath::Abs(y)<42+Radius&&(R.Map==0?FMath::Abs(i%4)!=2:h%3!=0))return true;
    if(R.Map==0&&h%4!=2&&h%3&&FMath::Abs(x-273)<109+Radius&&FMath::Abs(y-650)<109+Radius)return true;
    return false;
}
FVector AShiftPilot::Slide(FVector P,FVector Delta,float Radius) const
{
    FVector V=P;
    V.X+=Delta.X;if(Blocked(V,Radius))V.X=P.X;
    V.Y+=Delta.Y;if(Blocked(V,Radius))V.Y=P.Y;
    return V;
}
