#include "ShiftMode.h"
namespace {
struct FRecipe {
    FString Id;
    int Route,Tier;
    FString Title,Desc;
    TArray<FString> Parents;
    FString Event;
    TArray<FString> Results;
    FString Cost;
    float Score[3];
};
const TArray<FRecipe>& Recipes(){
    static const TArray<FRecipe> List={
#include "Cartridges.inl"
    };
    return List;
}
bool Eligible(const FRecipe& M,const FRun& R){
    auto& Id=M.Id;
    const int k=M.Route;
    if(k==13){
        if(Id==TEXT("supply_med"))return R.HP<R.Max*.60;
        if(Id==TEXT("supply_service"))return R.Ammo<R.Cap*.5f&&R.Charge<90&&R.Beam<=0;
        return R.CD[0]>3||R.CD[1]>4;
    }
    if(k<5&&R.Element!=k)return R.Element<0&&Id.EndsWith(TEXT("0"));
    if(Id.EndsWith(TEXT("Z")))return R.Level>=10&&R.Has(*Id)<3&&R.Has(*M.Parents[0]);
    if(R.Has(*Id))return false;
    const bool Skill=Id.Len()==2&&(Id[1]=='E'||Id[1]=='Q'||Id[1]=='X');
    if(Skill&&((k<5&&Id[1]=='X')||R.Level<(Id[1]=='X'?5:3)))return false;
    if(Id.EndsWith(TEXT("K"))){
        if(R.Level<(k<5?10:8))return false;
        if(k<5){
            if(R.Mod[k]<4)return false;
            for(auto& N:Recipes())if(N.Route==k&&N.Tier>=3&&R.Has(*N.Id)&&(N.Id.Contains(TEXT(":"))||N.Id.EndsWith(TEXT("2"))))return true;
            return false;
        }
    }
    if(Skill||Id.Contains(TEXT(":"))){
        for(auto& Parent:M.Parents)if(R.Has(*Parent))return true;
        return false;
    }
    for(auto& Parent:M.Parents)if(!R.Has(*Parent))return false;
    return true;
}
FMod Card(const FRecipe& M){
    return {M.Route,M.Tier,0,M.Title,M.Desc,M.Id};
}
}
TArray<FMod> AShiftPilot::Album(int Route) const {
    TArray<FMod> Out;
    for(auto& M:Recipes())if(M.Route==Route)Out.Add(Card(M));
    Out.StableSort([](const FMod& A,const FMod& B){return A.Tier<B.Tier;});
    return Out;
}
void AShiftPilot::RollCards(){
    // Choose a route once per offer, then sample its currently reachable frontier.
    TArray<const FRecipe*> Pools[14];
    for(auto& M:Recipes())if(Eligible(M,R))Pools[M.Route].Add(&M);
    for(int j=0;j<3;j++){
        auto Weight=[&](int k){
            return k==13?(R.HP<R.Max*.4?1.21f:.48f):(.94f+.14f*FMath::Min(R.Mod[k],7))*(k==R.Element?1.68f:1.f);
        };
        float Total=0;
        for(int k=0;k<14;k++)if(Pools[k].Num())Total+=Weight(k);
        if(Total<=0)break;
        float Roll=FMath::FRand()*Total;
        for(int k=0;k<14;k++){
            auto& Pool=Pools[k];
            if(!Pool.Num()||(Roll-=Weight(k))>.00001)continue;
            float Best=-1;
            const FRecipe* Pick=Pool[0];
            for(auto* M:Pool){
                float Score=M->Score[FMath::Max(R.Map,R.Level>=20?2:R.Level>=9?1:0)];
                for(auto& Id:M->Parents)if(R.Has(*Id))Score+=.65f;
                if(M->Event==TEXT("low"))Score+=R.HP<R.Max*.4f?2.f:-1.5f;
                if(M->Id==TEXT("supply_med"))Score+=5;
                float Ticket=FMath::Pow(FMath::Max(.0001f,FMath::FRand()),1.f/FMath::Max(1.f,Score));
                if(Ticket>Best){Pick=M;Best=Ticket;}
            }
            R.Cards.Add(Card(*Pick));Pool.Reset();break;
        }
    }
}
void AShiftPilot::Install(const FMod& M){
    const FString Id=M.Id;
    const int k=M.Route;
    if(k==13){
        if(Id==TEXT("supply_med"))R.HP=FMath::Min(R.Max,R.HP+R.Max*.3f);
        if(Id==TEXT("supply_service")){R.Reload=0;R.Ammo=R.Cap;R.Charge=FMath::Min(100.f,R.Charge+16);}
        if(Id==TEXT("supply_cool"))for(int n:{0,1})R.CD[n]=FMath::Max(0.f,R.CD[n]-5);
        return;
    }
    R.Installed.FindOrAdd(Id)++;R.Mod[k]++;
    if(Id.Contains(TEXT(":"))){
        for(int i=0;i<Recipes().Num();i++)if(Recipes()[i].Id==Id)R.Triggers.AddUnique(i);
    }
    if(Id==TEXT("RA")){R.Cap+=6;R.Ammo+=6;}
    if(Id==TEXT("H0"))R.Max+=25;
    if(Id==TEXT("HA"))R.Shield+=18;
    if(k<5){
        R.Element=k;
        if(R.Mod[k]==5){
            R.Upgraded=true;R.Charge=100;R.Changed=Id.Left(1)+TEXT("X");
            Play(TEXT("ult_ready"));Enter(EShiftPage::Mutation);
        }
    }
}
void AShiftPilot::Event(const TCHAR* Key,FVector P){
    if(R.Duel)return;
    for(int i:R.Triggers){
        const auto& M=Recipes()[i];
        if(M.Event!=Key||R.TimeOf(*M.Id)>0)continue;
        if(M.Cost==TEXT("water")){if(R.Ammo<3||R.Reload>0)continue;R.Ammo-=3;}
        if(M.Cost==TEXT("pressure")){if(R.Charge<6)continue;R.Charge-=6;}
        auto& K=M.Event;
        R.TimeOf(*M.Id)=K==TEXT("scope")||K==TEXT("evade")?4:K==TEXT("far")||K==TEXT("close")?5:K==TEXT("low")?7:K==TEXT("hurt")?6:K==TEXT("last")?2:K==TEXT("pick")?3:.1;
        for(auto& Fx:M.Results)Effect(Fx,P);
    }
}
void AShiftPilot::BeginRefill(){
    R.Dry=!R.Ammo;R.Partial=!R.Dry&&R.Ammo<=R.Cap*.5;
    R.Reload=1;R.Zoom=0;R.Sweet=FMath::FRandRange(.18,.8);
    if(R.Has(TEXT("DB")))for(auto& Z:R.Fields)if(Z.Name==TEXT("buoy")&&FVector::Dist2D(Z.P,R.P)<520)R.TimeOf(TEXT("quick"))=2;
    Play(TEXT("water_reload"));
}
void AShiftPilot::Refill(bool Perfect){
    R.Reload=0;R.Ammo=R.Cap;R.Refilled=0;
    Play(Perfect?TEXT("charge_ready"):TEXT("water_lock"));
    if(Perfect){R.Boost=3;Announce(TEXT("完美换水"),1);R.TimeOf(TEXT("click"))=.24;}
    if(Perfect){
        if(Socket(0))Effect(TEXT("crosswake"),R.P);
        if(Socket(8)){R.Shield+=16;R.TimeOf(TEXT("guarded"))=8;
            if(Socket(8)>1){Effect(TEXT("hammer"),R.P);for(auto& T:R.Enemies)if(!T.Boss&&FVector::Dist(R.P,T.P)<618)T.Ice=1.12;}
        }
        if(Socket(4)>1)R.TimeOf(TEXT("loaded"))=3;
    }
    if(R.Dry)Event(TEXT("empty"),R.P);
    if(R.Partial){
        Event(TEXT("reload"),R.P);R.TimeOf(TEXT("loaded"))=3;
        if(R.Has(TEXT("R0")))R.Boost=FMath::Max(1.4f,R.Boost);
        if(R.Has(TEXT("O0")))Effect(TEXT("lens"),R.P);
        if(R.Has(TEXT("HB"))&&R.TimeOf(TEXT("bruise"))>0)Effect(TEXT("brace"),R.P);
        if(R.Has(TEXT("FB2")))for(auto& E:R.Enemies)if(E.Mark==2&&E.Burn>0)E.Burn+=2;
    }
    R.Dry=R.Partial=false;
}
