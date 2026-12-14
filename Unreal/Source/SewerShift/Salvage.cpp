#include "ShiftMode.h"
namespace {
struct FStationCore {const TCHAR* Title; int A,B; const TCHAR* Base; const TCHAR* Sync;};
const FStationCore Disks[]={
#include "Cores.inl"
};
}
int AShiftPilot::Socket(int Id) const {
    if(!R.Cores.Contains(Id))return 0;
    auto& Disk=Disks[Id];
    auto Count=[&](int k){
        int N=0;
        const TCHAR* Codes=TEXT("PLFIWRMHGODV");
        for(auto& Pair:R.Installed)if(Pair.Key.Len()&&Pair.Key[Pair.Key[0]=='J'?1:0]==Codes[k])N++;
        return N;
    };
    return 1+int(Count(Disk.A)>=2||Count(Disk.B)>=2);
}
FMod AShiftPilot::Core(int Id) const {
    auto& Disk=Disks[Id];
    return {Disk.A,2,Id,Disk.Title,FString(Disk.Base)+TEXT(" 共鸣后，")+Disk.Sync,FString::FromInt(Disk.B)};
}
void AShiftPilot::Reward(){
    R.Contract=0;R.Cards.Reset();
    TArray<int> Pool;
    for(int j=0;j<12;j++)if(!R.Cores.Contains(j))Pool.Add(j);
    while(R.Cards.Num()<3&&Pool.Num()){
        int j=FMath::RandRange(0,Pool.Num()-1);
        R.Cards.Add(Core(Pool[j]));Pool.RemoveAtSwap(j);
    }
    Enter(EShiftPage::Cores);Play(TEXT("level"));
}
void AShiftPilot::Salvage(float dt){
    if(R.Duel||R.Time>=240){R.Contract=0;return;}
    int Slot=R.Time>=20&&R.Time<103?1:R.Time>=126&&R.Time<218?2:0;
    if(!Slot){R.Contract=0;return;}
    if(R.Seen<Slot){
        R.Contract=R.Seen=Slot;R.Held=0;R.Waves=0;
        for(int k=0;k<32;k++){
            R.Depot=R.P+FRotator(0,Yaw+19*k,0).Vector()*1350;R.Depot.Z=0;
            if(!Blocked(R.Depot,168))break;
        }
        Announce(Slot==1?TEXT("守住金色泵站"):TEXT("追上金冠精英"));Play(TEXT("level"),.55);
        if(Slot==2){
            Spawn(false);auto& E=R.Enemies.Last();E.Elite=true;R.Elite=E.Serial;
            E.P.X=R.Depot.X;E.P.Y=R.Depot.Y;E.Max*=4.5;E.HP=E.Max;E.Size*=1.39;E.Speed*=1.16;
        }
    }
    if(R.Contract==1){
        if(FVector::Dist2D(R.P,R.Depot)<500){
            R.Grace=1.8;R.Held+=dt/9;
            if(!R.Waves||(R.Waves==1&&R.Held>=.5)){
                for(int j=0;j<3;j++)Spawn(false);R.Waves++;
            }
        }else if((R.Grace-=dt)<=0)R.Held=FMath::Max(0.f,R.Held-dt*.045f);
        if(R.Held>=1)Reward();
    }
    if(R.Contract==2){
        for(auto& E:R.Enemies)if(E.Serial==R.Elite){R.Depot=E.P;R.Held=1-E.HP/E.Max;break;}
    }
}
