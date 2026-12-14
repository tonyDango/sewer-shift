#include "ShiftMode.h"
#include "Components/PointLightComponent.h"
#include "Patterns.inl"
using namespace Shift;

void AShiftPilot::Announce(const FString& Name,float Duration)
{
    R.Message=Name;R.Notice=Duration;
}
void AShiftPilot::Start(bool Melee)
{
    R=FRun();R.Duel=Melee;R.Next=.5;R.Charge=25;
    R.Aim=FRotator(-5,0,0).Vector();
    Yaw=0;Pitch=-5;Walk=0;Spin=0;
    Enter(EShiftPage::Run);
    Rebuild(FIntPoint::ZeroValue);
    Announce(Melee?Bosses[0]:Maps[0]);
    Score(Melee?TEXT("iron"):TEXT("current"));
    if(Melee){Spawn(true);R.Lock=true;}
    else for(int i=0;i<4;i++)Spawn(false);
}
void AShiftPilot::Deal(bool Relic)
{
    static const TCHAR* Names[][2]={
        {TEXT("浸蚀"),TEXT("孢子弹")},{TEXT("聚电"),TEXT("跃迁")},{TEXT("爆燃"),TEXT("火星")},{TEXT("深冻"),TEXT("裂晶")},{TEXT("高压"),TEXT("扩孔")},
        {TEXT("快拆"),TEXT("扩容")},{TEXT("疾行"),TEXT("二次加压")},{TEXT("防护服"),TEXT("减震层")},{TEXT("虹吸"),TEXT("回收")},{TEXT("锐化"),TEXT("稳压")},{TEXT("超频"),TEXT("返流")},{TEXT("移形"),TEXT("反震")}
    };
    static const TCHAR* Text[][2]={
        {TEXT("水弹附毒，中毒时间延长"),TEXT("毒雾会腐蚀附近更多敌人")},
        {TEXT("电击伤害提升"),TEXT("闪电跳向更多目标")},
        {TEXT("点燃敌人，延长燃烧时间"),TEXT("火球爆炸范围扩大")},
        {TEXT("冰针减速更久"),TEXT("攻击减速的敌人会造成额外伤害")},
        {TEXT("水弹可以穿透更多敌人"),TEXT("喷出的水弹更粗，冲击更强")},
        {TEXT("换水更快，换好后短暂提高射速"),TEXT("水箱能多装四发水弹")},
        {TEXT("移速提升，冲撞伤害增加"),TEXT("缩短 Q 的冷却时间")},
        {TEXT("提高生命上限，获得少量护盾"),TEXT("受击伤害降低")},
        {TEXT("扩大经验吸取范围"),TEXT("拾取经验时为 X 充能")},
        {TEXT("开镜蓄力更快"),TEXT("满蓄力射击伤害提升")},
        {TEXT("缩短 E 的冷却时间"),TEXT("E 命中时为 X 充能")},
        {TEXT("缩短闪避冷却，完美闪避获得护盾"),TEXT("完美闪避震伤周围敌人并为 X 充能")}
    };
    R.Cards.Reset();
    if(Relic){
        if(R.Super<0){
            const TCHAR* Notes[]={TEXT("卷起身边的敌人，沿途持续造成伤害"),TEXT("冻结视野内的敌人，随后粉碎冰层"),TEXT("召来数道雷击，优先攻击首领")};
            for(int i=0;i<3;i++)R.Cards.Add({12,1,i,Relics[i],Notes[i]});
        }else{
            R.Cards.Add({12,2,0,TEXT("过载"),TEXT("绝技伤害翻倍")});
            R.Cards.Add({12,2,1,TEXT("再临"),TEXT("绝技的冷却时间大幅缩短")});
            R.Cards.Add({12,2,2,TEXT("余响"),TEXT("施放绝技后立即充满 X 并恢复护盾")});
        }
    }else{
        TArray<int> Pool;
        for(int k=0;k<12;k++)if((k>=5||R.Element<0||k==R.Element)&&R.Mod[k]<8)Pool.Add(k);
        for(int i=0;i<3&&Pool.Num();i++){
            float Sum=0;
            auto Weight=[&](int k){return (k==R.Element?2.9f:k<5?.71f:1.f)+R.Mod[k]*.29f+((k==11||k==9)&&R.Map>0?.4f:0.f);};
            for(int k:Pool)Sum+=Weight(k);
            float Roll=FMath::FRand()*Sum;
            int k=Pool.Last();
            for(auto n:Pool)if((Roll-=Weight(n))<=0){k=n;break;}
            Pool.Remove(k);
            int branch=FMath::RandRange(0,1);
            if(R.Branches[k][branch]>=4)branch=1-branch;
            int Rank=1+R.Branches[k][branch];
            FString Desc=Text[k][branch];
            if(k<5&&R.Mod[k]==4)Desc=TEXT("X 异变生效。")+Desc;
            R.Cards.Add({k,Rank,branch,Names[k][branch],Desc});
        }
        if(R.HP<R.Max*.6&&FMath::FRand()<.38&&R.Cards.Num())R.Cards.Last()={13,1,0,TEXT("急救"),TEXT("立即恢复三成生命值")};
        if(R.Cards.IsEmpty()){R.Charge=100;R.Shield=35;return;}
    }
    Play(TEXT("level"));Enter(Relic?EShiftPage::Relic:EShiftPage::Cards);
}
void AShiftPilot::Accept(int N)
{
    auto M=R.Cards[N];int k=M.Route,b=M.Path;
    Enter(EShiftPage::Run);
    if(k==12){
        if(R.Super<0)R.Super=b;
        else{R.Phase=b+1;if(b==1)R.MaxCD[3]=48;}
        R.CD[3]=0;R.Transition=3;return;
    }
    if(k==13){R.HP=FMath::Min(R.Max,R.HP+R.Max*.3f);return;}
    R.Mod[k]++;R.Branches[k][b]++;
    if(k<5){
        R.Element=k;
        if(R.Mod[k]==5){R.Upgraded=true;R.Charge=100;Announce(FString(Routes[k])+TEXT("异变   /   X"),3);Play(TEXT("ult_ready"));}
    }
    if(k==5&&b==1){R.Cap+=4;R.Ammo+=4;}
    if(k==7&&b==0){R.Max+=12;R.Shield+=12;}
    R.MaxCD[0]=8-1.1*R.Branches[6][1];R.MaxCD[1]=10-1.4*R.Branches[10][0];
}
void AShiftPilot::Burst(FVector P,const FString& Name,int Count,float Force)
{
    for(int i=0;i<Count&&R.FX.Num()<310;i++){
        float Age=FMath::FRandRange(.19,.6);
        R.FX.Add({P,(FMath::VRand()+FVector(0,0,.43))*Force,Name,Age,Age,FMath::FRandRange(.045f,.17f)});
    }
}
void AShiftPilot::Spawn(bool Boss)
{
    FThreat E;E.Boss=Boss;E.Serial=R.NextSerial++;
    int Tier=FMath::Clamp(int(R.Time/63),0,3);
    E.Kind=R.Duel?((R.Round%2)?5:4):R.Map*2+int(Boss||(Tier&&FMath::RandRange(0,4)<Tier));
    E.Size=Boss?(R.Duel?1.26f:2.13f):E.Kind%2?1.02f:.8f;
    E.HP=Boss?(R.Duel?345+R.Round*135:1280+R.Map*1370):46+R.Map*27+Tier*8+(E.Kind%2)*47;
    E.Max=E.HP;E.Speed=Boss?247:144+R.Map*33+Tier*16+FMath::RandRange(-34,39);
    E.Bars=R.Duel?1+(R.Round>=2)+(R.Round>=5):1;
    E.Move=FMath::RandRange(0,3);
    E.Rest=Boss?1.35:.75;
    float Range=R.Duel?527:Boss?1210:R.Time<1?1160:1900;
    for(int i=0;i<40;i++){
        float Angle=i==0&&Boss?Yaw:Yaw+FMath::FRandRange(-1.f,1.f)*((R.Time<1&&!Boss)?32:180);
        E.P=R.P+FRotator(0,Angle,0).Vector()*Range;
        if(!Blocked(E.P,44))break;
    }
    E.P.Z=R.Map==1?Boss?270:135:0;
    R.Enemies.Add(E);
    if(Boss)Play(TEXT("boss"));
}
void AShiftPilot::Hit(FThreat& E,float Damage,int Element,bool Trigger)
{
    if(E.HP<=0)return;
    if(R.Duel&&Trigger&&E.Stun<=0){
        if(E.Wind>0&&E.Wind<.23&&E.Move%3!=1){
            E.Stance+=4;R.Stance+=15;Play(TEXT("boss_deflect"));
            Burst(E.P+FVector(0,0,128),TEXT("DropSun"),14,430);return;
        }
        if(E.Wind<=0&&E.Rest<.3){Damage*=.21;E.Stance+=9;Play(TEXT("boss_block"));}
    }
    if(Element>=0&&Trigger){
        if(Element==0||Element==2){E.Burn=2+R.Branches[Element][0]*.64;E.Mark=Element;}
        if(Element==3){
            if(E.Slow>0)Damage*=1+.27*R.Branches[3][1];
            E.Slow=1+.38*R.Branches[3][0];
        }
        if(Element==1||Element==0||Element==2){
            int Left=Element==1?2+R.Branches[1][1]:6;
            float Range=Element==1?520:145+R.Branches[Element][1]*57;
            for(auto& Other:R.Enemies)if(&Other!=&E&&Left>0&&Other.HP>0&&FVector::Dist(Other.P,E.P)<Range){
                Left--;
                if(Element==1){
                    for(int k=0;k<12;k++)R.FX.Add({FMath::Lerp(E.P,Other.P,k/12.)+FVector(0,0,85)+FMath::VRand()*8,{},TEXT("DropSun"),.15,.15,.12});
                }
                Hit(Other,Damage*(Element==1?.51:.33),Element,false);
            }
        }
    }
    if(Trigger){
        E.Flash=.11;R.Flash=.12;
        const TCHAR* Samples[]={TEXT("contact_p0"),TEXT("contact_l0"),TEXT("contact_f0"),TEXT("contact_i0"),TEXT("contact_w1")};
        Play(R.Duel?TEXT("light"):Element<0?TEXT("water_body_1"):Samples[Element],.64,FMath::FRandRange(.93,1.08));
        Burst(E.P+FVector(0,0,87),Element>=0?Glow[Element]:TEXT("DropTube"),7,230);
        if(R.Beam<=0)R.Charge=FMath::Min(100.f,R.Charge+(R.Duel?6.f:1.6f));
    }
    E.HP-=Damage;
    if(R.Notes.Num()<55&&Damage>=3)R.Notes.Add({E.P+FVector(0,0,155*E.Size),FString::FromInt(FMath::CeilToInt(Damage)),.58f,Trigger?FLinearColor(1,.83,.5):FLinearColor(.28,.85,1)});
    if(R.Duel&&E.HP<=0&&E.Stun<=0){E.HP=1;E.Stance=100;}
}
void AShiftPilot::Take(float Loss)
{
    if(R.Inv>0||R.Execute>0){
        if(R.Dash>0&&!R.Perfect){
            R.Perfect=true;Play(TEXT("perfect_dodge"));Announce(TEXT("完美闪避"),.9);
            Burst(R.P+FVector(0,0,104),TEXT("DropMoon"),16,270);
            R.Shield=FMath::Min(42.f,R.Shield+R.Branches[11][0]*6);
            R.Charge=FMath::Min(100.f,R.Charge+8+5*R.Mod[11]);
            if(R.Branches[11][1])for(auto& E:R.Enemies)if(FVector::Dist(E.P,R.P)<650)Hit(E,49*R.Branches[11][1],R.Element,false);
        }
        return;
    }
    float Amount=Loss*(1-R.Branches[7][1]*.106);
    R.HP=FMath::Max(0.f,R.HP-FMath::Max(0.f,Amount-R.Shield));
    R.Shield=FMath::Max(0.f,R.Shield-Amount);
    R.Inv=.45;R.Hit=.43;Play(TEXT("hurt"));
}
void AShiftPilot::Fire()
{
    if(R.Duel){
        R.Slash=.43;R.Fire=.49;R.Chain=(R.Chain+1)%4;
        Play(TEXT("thrust"));
        for(auto& E:R.Enemies){
            float Dist=FVector::Dist2D(R.P,E.P);
            if(E.Stun>0&&Dist<340){
                R.Execute=1.53;R.Inv=1.79;
                Yaw=(E.P-R.P).Rotation().Yaw;
                Play(TEXT("deathblow"));Burst(E.P+FVector(0,0,105),TEXT("DropSun"),33,630);
                if(--E.Bars>0){E.HP=E.Max;E.Stance=0;E.Stun=0;E.Rest=2.4;}
                else E.HP=0;return;
            }
            if(Dist<285&&FVector::DotProduct(R.Aim,(E.P-R.P).GetSafeNormal2D())>.12){
                Hit(E,R.P.Z>14?53:R.Chain==0?42:28);
                E.Stance+=R.Chain?5:10;
            }
        }
    }else{
        if(R.Ammo<=0||R.Beam>0)return;
        bool Focus=R.Zoom>=.99;
        auto D=R.Aim;
        FVector Start=R.P+FVector(0,0,127)+D*69+FRotator(0,Yaw+90,0).Vector()*17;
        FVector Destination=Eye+D*2500;
        double Best=1e5;
        for(auto& E:R.Enemies){
            FVector Pt=E.P+FVector(0,0,E.Size*76);
            double T=(Pt-Eye).Dot(D);
            double Error=FVector::Distance(Pt,Eye+T*D);
            if(T>0&&T<Best&&Error<E.Size*81+31){Best=T;Destination=Pt;}
        }
        float Damage=(31+1.5*R.Level+4*R.Mod[1]+4*R.Mod[4])*(Focus?3.4+.76*R.Branches[9][1]:1.);
        FShot B;
        B.P=Start;B.V=(Destination-Start).GetSafeNormal()*3850;B.Damage=Damage;B.Size=Focus?.28:.116+.027*R.Branches[4][1];
        B.Pierce=R.Branches[4][0]+int(Focus);
        R.Shots.Add(B);
        R.Fire=FMath::Max(.103f,.26f-.006f*R.Mod[5]-.004f*R.Level)*(R.Boost>0?.69:1);
        R.Zoom=0;R.Flash=.13;
        const TCHAR* Cues[]={TEXT("sludge_jet"),TEXT("arc"),TEXT("flame"),TEXT("frost"),TEXT("rail")};
        Play(R.Element>=0?Cues[R.Element]:TEXT("water_shot"),.51,FMath::FRandRange(.94,1.07));
        if(--R.Ammo==0){R.Reload=1;R.Sweet=FMath::FRandRange(.18,.8);Play(TEXT("water_reload"));}
    }
}
void AShiftPilot::Skill(int N)
{
    if(R.CD[N]>0||(N==2&&R.Charge<100)||(N==3&&R.Super<0))return;
    R.CD[N]=R.MaxCD[N];
    FVector Center=R.P;
    float Radius=490,Damage=65+R.Level*3;
    if(N==0){
        R.DashDir=R.Velocity.IsNearlyZero()?R.Aim.GetSafeNormal2D():R.Velocity.GetSafeNormal2D();
        R.Dash=.38;R.Inv=.46;R.Perfect=false;R.Slash=.39;
        Damage+=R.Mod[6]*16;Radius=260;
        Play(TEXT("water_dash"));
    }else if(N==1){
        Play(TEXT("water_control"));R.Slash=.42;R.Inv=.32;
        Center+=R.Aim*265;Radius=585;
        Burst(Center+FVector(0,0,92),R.Element<0?TEXT("DropTube"):Glow[R.Element],60,1140);
    }else if(N==2){
        R.Charge=0;R.Reload=0;R.Ammo=R.Cap;R.Inv=.85;Play(TEXT("ult"));
        if(!R.Duel){R.Beam=R.Upgraded?7.5:5.5;return;}
        R.Slash=.43;Radius=835;Damage=168;
        if(R.Enemies.Num())Yaw=(R.Enemies[0].P-R.P).Rotation().Yaw;
    }else{
        Play(TEXT("flood_reversal"));R.Inv=1.7;Radius=R.Super==0?1340:2650;Damage=(R.Phase==1?2:1)*(R.Super==2?620:295);
        if(R.Super==0)R.Control=6.5;
        if(R.Phase==3){R.Charge=100;R.Shield=40;}
    }
    for(auto& E:R.Enemies){
        float Dist=N==0?FMath::PointDistToSegment(E.P,R.P,R.P+R.DashDir*610):FVector::Dist2D(E.P,Center);
        if(Dist>Radius)continue;
        if(N==1&&!R.Duel){E.Slow=2.7;R.Charge=FMath::Min(100.f,R.Charge+R.Branches[10][1]*3);}
        if(N==3){
            if(R.Super==1)E.Slow=7;
            for(int j=0;j<13;j++)R.FX.Add({E.P+FVector(0,0,60*j),{},R.Super==1?TEXT("DropMoon"):TEXT("DropSun"),.57,.57,.6});
        }
        Hit(E,Damage,R.Element);
        if(R.Duel)E.Stance+=12;
    }
}
static void CountDown(float& Value,float Step){Value=FMath::Max(0.f,Value-Step);}
void AShiftPilot::Think(FThreat& E,float dt)
{
    if(E.HP<=0)return;
    CountDown(E.Flash,dt);CountDown(E.Slow,dt);
    if(E.Burn>0){
        CountDown(E.Burn,dt);CountDown(E.Tick,dt);
        if(E.Tick<=0){E.Tick=.43;Hit(E,9+R.Mod[E.Mark]*3,E.Mark,false);}
        if(E.HP<=0)return;
    }
    FVector To=R.P-E.P;
    float Dist=To.Size2D();
    auto Dir=To.GetSafeNormal2D();
    if(E.Stun>0){
        CountDown(E.Stun,dt);
        if(E.Stun<=0){E.Stance=35;E.Rest=.7;}
        return;
    }
    if(E.Stance>=100){
        E.Stun=4.6;E.Wind=0;E.Combo=0;Play(TEXT("boss_break"));Announce(TEXT("靠近后按左键处决"));return;
    }
    if(R.Control>0&&!E.Boss){
        E.P.Z=FMath::FInterpTo(E.P.Z,410.f,dt,5);
        E.P+=Dir*dt*FMath::Clamp(Dist*1.7f-280,-240.f,965.f)+Dir.RotateAngleAxis(90,FVector::UpVector)*dt*465;
        CountDown(E.Tick,dt);
        if(!E.Tick){Hit(E,57,R.Element,false);E.Tick=.22;}
        return;
    }
    float Height=R.Map==1?(E.Boss?249:144)+42*FMath::Sin(R.Time*1.9+E.Move):0;
    E.P.Z=FMath::FInterpTo(E.P.Z,double(Height),dt,6.);
    if(E.Slow>0)dt*=E.Boss?.58:.23;
    CountDown(E.Rest,dt);
    if(R.Duel){
        auto& Deck=Patterns[R.Round];
        auto& Pattern=Deck[E.Deck];
        if(E.Wind<=0){
            if(E.Rest>0)return;
            if(E.Combo==0&&Dist>Pattern.Start){
                E.P=Slide(E.P,Dir*E.Speed*dt);return;
            }
            auto& Beat=Pattern.Beats[E.Combo];
            E.Wind=E.Lead=Beat.Lead;E.Blue=Beat.Cue=='B';E.Aim=Dir;E.Start=E.P;
            Play(E.Blue?TEXT("blue_tell"):TEXT("red"),.48);
        }
        CountDown(E.Wind,dt);
        auto& Beat=Pattern.Beats[E.Combo];
        if(E.Wind>.16)E.Aim=Dir;
        if(E.Wind<.24&&Dist>162)E.P=Slide(E.P,E.Aim*dt*710);
        if(E.Wind>0)return;
        float Side=FMath::Abs(E.Aim.Cross(To).Z);
        bool Near=Dist<Beat.Reach+63;
        bool Aligned=Beat.Area=='O'||(Beat.Area=='L'?(Side<Beat.Arc+62&&E.Aim.Dot(Dir)>0):E.Aim.Dot(Dir)>FMath::Cos(FMath::DegreesToRadians(Beat.Arc*.63)));
        Burst(E.P+E.Aim*143+FVector(0,0,108),E.Blue?TEXT("DropMoon"):TEXT("DropStop"),15,370);
        if(Near&&Aligned){
            if(R.Inv>0)Take(0);
            else if(!E.Blue&&R.Guard>0&&R.Stun<=0){
                bool Exact=R.Guard>.103;
                E.Stance+=Exact?32:19;R.Guard=0;R.Stance=FMath::Max(0.f,R.Stance-(Exact?11:4));
                Play(Exact?TEXT("perfect_deflect"):TEXT("deflect"));
                R.Charge=FMath::Min(100.f,R.Charge+15);
                Burst(R.P-Dir*48+FVector(0,0,129),Exact?TEXT("DropSun"):TEXT("DropTube"),Exact?35:12,620);
                Announce(Exact?TEXT("完美弹反"):TEXT("弹反"),.55);
            }else if(!E.Blue&&R.Guarding&&R.Stun<=0){R.Stance+=29;Play(TEXT("guard"));}
            else Take(Beat.Weight*(13+R.Round*2));
        }
        if(++E.Combo>=Pattern.Beats.Num()){
            E.Combo=0;E.Rest=Pattern.Rest;E.Move++;
            E.Deck=E.HP<E.Max*.52f&&E.Move%3==0?Deck.Num()-1:E.Move%(Deck.Num()-1);
        }
        return;
    }
    if(E.Wind>0){
        CountDown(E.Wind,dt);
        if(E.Wind>0)return;
        int Attack=E.Move%4;
        if(Dist<181*E.Size&&R.P.Z<102)Take(E.Boss?24+4*R.Map:10+3*R.Map);
        if(E.Boss||E.Kind%2||R.Map==1){
            int N=E.Boss?3+2*R.Map+(E.HP<E.Max*.5?4:0):1+R.Map;
            auto Origin=E.P+FVector(0,0,89*E.Size);
            if(Attack==1&&E.Boss){
                E.P=Slide(E.P,E.Aim.GetSafeNormal2D()*FMath::Min(425.f,Dist),35);
                if(FVector::Dist2D(R.P,E.P)<304&&R.P.Z<90)Take(26);
                PhysicsBurst(E.P+FVector(0,0,56),6);
            }
            if(Attack==2&&E.Boss){N=17+R.Map*6;Play(TEXT("seismic_impact"));}
            for(int i=0;i<N;i++){
                float Angle=Attack==2&&E.Boss?i*360.f/N:(i-(N-1)*.5f)*9;
                FVector Aim=(R.P+FVector(0,0,87)-Origin).GetSafeNormal();
                FShot B;B.P=Origin;B.Foe=true;B.V=Aim.RotateAngleAxis(Angle,FVector::UpVector)*(454+89*R.Map);
                B.Size=E.Boss?.39:.26;B.Damage=E.Boss?18+R.Map*4:9+2*R.Map;R.Shots.Add(B);
            }
        }
        E.Move++;E.Rest=E.Boss?1.38-R.Map*.16:E.Kind%2?2.6:1.1;return;
    }
    float Range=E.Boss?1380:E.Kind%2||R.Map==1?1070:126;
    if(E.Rest<=0&&Dist<Range){
        E.Wind=E.Lead=E.Boss?.88f:.58f;E.Aim=Dir;
        if(E.Boss)Play(TEXT("seismic_windup"));
        return;
    }
    if(Dist>(E.Boss?305:Range*.47)){
        FVector Move=Dir*E.Speed*dt;
        auto Next=Slide(E.P,Move);
        if(FVector::Dist2D(Next,E.P)<Move.Size()*.4)Next=Slide(E.P,Move.RotateAngleAxis(E.Move%2?72:-72,FVector::UpVector));
        E.P=Next;
    }else if(R.Map==1)E.P=Slide(E.P,Dir.RotateAngleAxis(90,FVector::UpVector)*dt*145);
}
void AShiftPilot::Game(float dt)
{
    float Old=R.Charge;
    for(float* T:{&R.Stun,&R.Dash,&R.Guard,&R.Inv,&R.Slash,&R.Hit,&R.Flash,&R.Fire,&R.Dodge,&R.Notice,&R.Boost,&R.ParryLock,&R.Control,&R.Beam})CountDown(*T,dt);
    for(float& CD:R.CD)CountDown(CD,dt);
    if(R.Transition>0){
        float Prev=R.Transition;CountDown(R.Transition,dt);
        if(Prev>=1.5&&R.Transition<1.5){
            R.Map++;R.Time=0;R.Night=false;R.Enemies.Reset();R.Gems.Reset();R.Shots.Reset();R.Next=.6;R.Outside=0;
            R.P=FVector(0,225,0);R.HP=FMath::Min(R.Max,R.HP+18);Rebuild(FIntPoint(0,0));
        }
        if(R.Transition<=0)Announce(Maps[R.Map]);
        return;
    }
    if(R.Execute>0){CountDown(R.Execute,dt);return;}
    if(R.Reload>0){
        CountDown(R.Reload,dt/(1.57-.18*R.Branches[5][0]));
        if(!R.Reload){R.Ammo=R.Cap;if(R.Branches[5][0])R.Boost=1+.4*R.Branches[5][0];Play(TEXT("water_lock"));}
    }
    if(R.Stance>=100){R.Stance=0;R.Stun=1.21;R.Guard=0;Play(TEXT("guard_break"));Announce(TEXT("架势崩溃"),1);}
    if(!R.Guarding)CountDown(R.Stance,dt*9);
    FVector Move=R.Stun>0?FVector::ZeroVector:R.Dash>0?R.DashDir*1540:R.Velocity;
    R.P=Slide(R.P,Move*dt);
    R.Rescue-=dt*1170;R.P.Z=FMath::Max(0.,R.P.Z+R.Rescue*dt);
    if(R.P.Z<=0)R.Rescue=0;
    Walk+=Move.Size2D()*dt*.024;
    FIntPoint Cell(FMath::RoundToInt(R.P.X/800),FMath::RoundToInt(R.P.Y/1600));
    if(FMath::Abs(Cell.X-Tile.X)>=2||Cell.Y!=Tile.Y)Rebuild(Cell);
    R.Total+=dt;R.Time+=dt;
    if(!R.Duel){
        if(R.Time>=240&&!R.Night){R.Center=R.P;R.Center.Z=0;R.Night=true;Spawn(true);Announce(TEXT("夜幕降临"),3.5);}
        if(R.Night){
            R.Radius=FMath::Max(595.f,2190-13*(R.Time-240));
            R.Outside=FVector::Dist2D(R.P,R.Center)>R.Radius?.6:0;
            if(R.Outside)Take(6);
        }
        R.Next-=dt;
        if(R.Next<=0){
            if(R.Enemies.Num()<40+R.Map*12)Spawn(false);
            R.Next=R.Night?3.74:FMath::Max(.29f,1.49f-.0039f*R.Time-.22f*R.Map);
        }
    }else if(!R.Enemies.Num()){
        R.Next-=dt;
        if(R.Next<=0){Spawn(true);Announce(Bosses[R.Round]);}
    }
    for(int i=0;i<R.Enemies.Num();i++){
        auto& E=R.Enemies[i];
        Think(E,dt);
        if(R.Beam>0){
            FVector Start=R.P+FVector(0,0,131);
            float Dist=FMath::PointDistToSegment(E.P+FVector(0,0,89*E.Size),Start,Start+R.Aim*4450);
            if(Dist<126*E.Size+(R.Upgraded?120:0)){
                if(R.Upgraded&&R.Element==0){E.Mark=0;E.Burn=6;}
                if(R.Upgraded&&R.Element==1){
                    for(auto& Enemy:R.Enemies)if(&Enemy!=&E&&FVector::Dist2D(Enemy.P,E.P)<570)Hit(Enemy,dt*178,1,false);
                }
                if(R.Upgraded&&R.Element==4&&E.Boss)Hit(E,dt*364,R.Element,false);
                if(R.Upgraded&&R.Element==3)E.Slow=1.4;
                Hit(E,dt*(R.Upgraded?865:454),R.Element,false);
                if(R.Upgraded&&R.Element==2){E.Mark=2;E.Burn=4;}
            }
        }
        if(!E.Boss)for(int j=0;j<i;j++){
            auto& O=R.Enemies[j];FVector D=E.P-O.P;
            if(D.Size2D()<97){auto Push=D.GetSafeNormal2D()*(97-D.Size2D())*.39;E.P=Slide(E.P,Push);if(!O.Boss)O.P=Slide(O.P,-Push);}
        }
    }
    for(int i=R.Shots.Num()-1;i>=0;i--){
        auto& B=R.Shots[i];FVector Last=B.P;
        B.P+=B.V*dt;B.Left-=dt;
        if(Blocked(B.P,2))B.Left=0;
        else if(B.Foe){
            if(FMath::PointDistToSegment(R.P+FVector(0,0,89),Last,B.P)<72){Take(B.Damage);B.Left=0;}
        }else for(auto& E:R.Enemies){
            if(E.HP<=0||B.Victims.Contains(E.Serial))continue;
            FVector Target=E.P+FVector(0,0,78*E.Size);
            if(FMath::PointDistToSegment(Target,Last,B.P)<81*E.Size+B.Size*44){
                B.Victims.Add(E.Serial);
                Hit(E,B.Damage,R.Element);
                if(B.Pierce--<=0){B.Left=0;break;}
            }
        }
        if(B.Left<=0)R.Shots.RemoveAtSwap(i);
    }
    for(int i=R.FX.Num()-1;i>=0;i--){auto& V=R.FX[i];V.P+=dt*V.V;V.V.Z-=dt*830;V.Left-=dt;if(V.Left<=0)R.FX.RemoveAtSwap(i);}
    for(int i=R.Notes.Num()-1;i>=0;i--){auto& N=R.Notes[i];N.P.Z+=dt*104;N.Left-=dt;if(N.Left<=0)R.Notes.RemoveAtSwap(i);}
    if(R.HP<=0){Enter(EShiftPage::Lost);return;}
    for(int i=R.Enemies.Num()-1;i>=0;i--){
        auto E=R.Enemies[i];
        if(E.HP>0){
            if(!E.Boss&&FVector::Dist2D(R.P,E.P)>3820)R.Enemies.RemoveAtSwap(i);
            continue;
        }
        R.Kills++;R.Enemies.RemoveAtSwap(i);
        Burst(E.P+FVector(0,0,73),TEXT("DropMire"),17,270);Play(TEXT("sludge_pop"));
        if(E.Boss){
            PhysicsBurst(E.P+FVector(0,0,110),13);
            if((!R.Duel&&R.Map==2)||(R.Duel&&R.Round==6)){Enter(EShiftPage::Won);return;}
            if(R.Duel){R.Round++;R.HP=FMath::Min(R.Max,R.HP+29);R.Next=2;R.Stance=0;}
            else{Deal(true);return;}
        }else{
            if(R.Gems.Num()>124)R.Gems.RemoveAt(0);
            auto Pt=E.P;Pt.Z=28;R.Gems.Add(Pt);R.Charge=FMath::Min(100.f,R.Charge+4);
        }
    }
    for(int i=R.Gems.Num()-1;i>=0;i--){
        auto& P=R.Gems[i];float Dist=FVector::Dist(R.P,P);
        if(Dist<495+113*R.Branches[8][0])P=FMath::VInterpConstantTo(P,R.P,dt,1180);
        if(Dist<72){
            R.XP+=4+R.Map;R.Gems.RemoveAtSwap(i);R.Charge=FMath::Min(100.f,R.Charge+R.Branches[8][1]*2);
            Play(TEXT("xp_pickup"),.45,.78+.57*R.XP/R.Need);
        }
    }
    if(R.Charge>=100&&Old<100){Play(TEXT("ult_ready"));Announce(TEXT("X   就绪"),1.6);}
    if(R.XP>=R.Need){R.Level++;R.XP-=R.Need;R.Need+=5;Deal();}
}
