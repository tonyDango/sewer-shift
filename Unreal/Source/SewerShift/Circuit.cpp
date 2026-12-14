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
        RollCards();
        if(!R.Cards.Num())return;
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
    Install(M);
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
    E.Size=Boss?(R.Duel?1.16f:1.58f):E.Kind%2?1.04f:.91f;
    E.HP=Boss?(R.Duel?345+R.Round*135:1280+R.Map*1370):46+R.Map*27+Tier*8+(E.Kind%2)*47;
    E.Max=E.HP;E.Speed=Boss?247:144+R.Map*33+Tier*16+FMath::RandRange(-34,39);
    E.Bars=R.Duel?1+(R.Round>=2)+(R.Round>=5):1;
    E.Move=Boss?0:FMath::RandRange(0,3);
    E.Rest=Boss?1.35:.75;
    float Range=R.Duel?527:Boss?1210:R.Time<1?1160:1900;
    for(int i=0;i<40;i++){
        float Angle=i==0&&Boss?Yaw:Yaw+FMath::FRandRange(-1.f,1.f)*((R.Time<1&&!Boss)?32:180);
        E.P=R.P+FRotator(0,Angle,0).Vector()*Range;
        if(!Blocked(E.P,44))break;
    }
    E.P.Z=R.Map==1?Boss?225:135:0;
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
        if(Element==0||Element==2){
            E.Burn=3.3;E.Mark=Element;E.Heat=FMath::Min(5,E.Heat+(Element==2));
            if(!Element)Effect(TEXT("gel"),E.P);
        }
        if(Element==3){
            if(E.Ice>0){
                E.Ice=0;E.Chill=0;Damage*=2.65;Play(TEXT("shatter"));
                Burst(E.P+FVector(0,0,86),TEXT("DropMoon"),21,590);
                if(R.Has(TEXT("IA")))for(auto& T:R.Enemies)if(&T!=&E&&FVector::Dist(T.P,E.P)<463)Hit(T,47,3,false);
            }else if(++E.Chill>=3){E.Ice=E.Boss?.6:1.86+.7*R.Has(TEXT("IB"));E.Chill=0;}
            E.Slow=2.3;
        }
        if(Element==1&&++R.Circuit>=3){
            R.Circuit=0;E.Shock=.37;ArcShock(E,Damage*.87,3);
        }
        if(Element==4&&!E.Boss)E.P=Slide(E.P,(E.P-R.P).GetSafeNormal2D()*43);
        if(E.Wet>0&&(Element==1||Element==3))Damage*=1.35;
    }
    if(!Trigger&&Damage>=9){E.Flash=.085;R.Flash=.076;}
    if(Trigger){
        E.Flash=.14;R.Flash=.12;R.Impact=.16;
        Zone(TEXT("splash"),E.P+FVector(0,0,81*E.Size),{},.23,Element<0?4:Element);
        const TCHAR* Samples[]={TEXT("contact_p0"),TEXT("contact_l0"),TEXT("contact_f0"),TEXT("contact_i0"),TEXT("contact_w1")};
        Play(R.Duel?TEXT("light"):Element<0?TEXT("water_body_1"):Samples[Element],.81,FMath::FRandRange(.93,1.08));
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
            Event(TEXT("evade"),R.P);
            if(Socket(3)){R.NextPulse=3;R.TimeOf(TEXT("fuse"))=0;}
            if(Socket(9)){Effect(TEXT("siphon"),R.P);R.TimeOf(TEXT("strong"))=8;}
            if(R.Has(TEXT("V0")))Effect(TEXT("hammer"),R.P);
            if(R.Has(TEXT("VA"))){R.Ammo=FMath::Min(R.Cap,R.Ammo+4);Effect(TEXT("lens"),R.P);}
            if(R.Has(TEXT("VB"))){Effect(TEXT("tow"),R.P);Effect(TEXT("siphon"),R.P);}
            if(R.Has(TEXT("VK")))Effect(TEXT("crosswake"),R.P);
            if(R.Has(TEXT("VZ")))for(int j=0;j<R.Has(TEXT("VZ"));j++)Effect(TEXT("icicle"),R.P);
            R.TimeOf(TEXT("evaded"))=.45;
            R.Charge=FMath::Min(100.f,R.Charge+8+5*R.Mod[11]);

        }
        return;
    }
    float Amount=Loss;float Before=R.HP,Plate=R.Shield;
    R.HurtSide=R.HurtSide<=0?1:-1;
    R.HP=FMath::Max(0.f,R.HP-FMath::Max(0.f,Amount-R.Shield));
    R.Shield=FMath::Max(0.f,R.Shield-Amount);
    R.Inv=.45;R.Hit=.45;
    if(Plate>0){
        Play(TEXT("shield_hit"));
        if(R.Shield<=0){R.TimeOf(TEXT("shield"))=14;if(R.Has(TEXT("JF")))Effect(TEXT("ember"),R.P);}
        if(R.Has(TEXT("HZ")))Zone(TEXT("bore"),R.P,R.Aim,.93,1+.34*R.Has(TEXT("HZ")));
    }
    if(Socket(5)&&!R.TimeOf(TEXT("seed"))){
        R.TimeOf(TEXT("seed"))=6;Effect(TEXT("spore"),R.P);
        if(Socket(5)>1){Effect(TEXT("siphon"),R.P);Effect(TEXT("guard"),R.P);}
    }
    if(Before>R.HP){
        R.LastLoss=Before-R.HP;R.TimeOf(TEXT("bruise"))=4.5;Event(TEXT("hurt"),R.P);
        Play(TEXT("hurt"),.98);
        Burst(R.P+FVector(0,0,131),TEXT("DropStop"),14,375);
    }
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
        float Damage=(35+1.65*R.Level+2.4*R.Mod[1]+2.8*R.Mod[4])*(Focus?3.2+.85*R.Has(TEXT("O0")):1.);
        bool Power=R.TimeOf(TEXT("loaded"))>0;
        if(Power&&R.Has(TEXT("RB")))Damage*=1.7;
        if(R.Has(TEXT("WB")))Damage*=.89;
        if(R.Has(TEXT("MK"))&&R.TimeOf(TEXT("landed"))>0)Damage*=1.49;
        R.TimeOf(TEXT("loaded"))=0;R.TimeOf(TEXT("focus"))=0;
        R.Recoil=.21;R.ShotCount++;
        if(R.Element==2){
            for(auto& T:R.Enemies){
                auto Offset=T.P+FVector(0,0,90)-Start;
                if(Offset.Size()<(Focus||R.Has(TEXT("FB"))?1320:R.Has(TEXT("FA"))?640:795)&&Offset.GetSafeNormal().Dot(D)>(Focus?.954:R.Has(TEXT("FA"))?.61:.79)){
                    T.Mark=2;T.Burn=3;T.Heat=FMath::Min(5,T.Heat+1);Hit(T,Damage*.66,2,false);
                }
            }
            Zone(TEXT("flame"),Start,D,.36,Focus?1.56:1);
        }
        FShot B;
        B.P=Start;B.V=(Destination-Start).GetSafeNormal()*3850;B.Damage=Damage;B.Size=Focus?.28:.116+.027*R.Has(TEXT("WA"));
        B.Pierce=(R.Element==4?1+R.Has(TEXT("WA")):0)+int(Focus);
        B.Focus=Focus;B.Last=R.Ammo==1;B.Power=Power;
        if(R.Element==0){B.Size=.29;B.Left=.39;}
        if(R.Element==2)B.Left=Focus?.37:.22;
        if(R.Has(TEXT("WB2"))&&R.ShotCount%4==0)for(int s:{-1,1}){auto T=B;T.V=B.V.RotateAngleAxis(s*18,FVector::UpVector);T.Damage*=.75;R.Shots.Add(T);}
        R.Shots.Add(B);
        const float Interval[]={.52,.31,.29,.38,.31};
        R.Fire=FMath::Max(.113f,(R.Element<0?.40f:Interval[R.Element])-.002f*R.Level)*(R.Boost>0?.69:1)*(R.Has(TEXT("WB"))?.77:1);
        R.Zoom=0;R.Flash=.13;
        const TCHAR* Cues[]={TEXT("sludge_jet"),TEXT("arc"),TEXT("flame"),TEXT("frost"),TEXT("rail")};
        Play(R.Element>=0?Cues[R.Element]:TEXT("water_shot"),.51,FMath::FRandRange(.94,1.07));
        R.Ammo=FMath::Max(0,R.Ammo-(R.Element==0?4:R.Element==2?2:1));if(!R.Ammo)BeginRefill();
    }
}
void AShiftPilot::Skill(int N)
{
    if((R.CD[N]>0&&!(N==0&&R.Turn>0))||(N==2&&R.Charge<100)||(N==3&&R.Super<0))return;
    bool Second=N==0&&R.Turn>0;
    float Radius=490,Damage=65+R.Level*3;
    if(!Second)R.CD[N]=R.MaxCD[N];
    if(!R.Duel){

        if(N==1){
            if(R.TimeOf(TEXT("strong"))){Damage*=1.83;R.TimeOf(TEXT("strong"))=0;}
            if(Socket(11)){R.TimeOf(TEXT("twin"))=.38;R.TwinDir=R.Aim;}
        }
        if(N==2&&Socket(6)){
            Effect(TEXT("nightshift"),R.P);
            if(Socket(6)>1){Effect(TEXT("crosswake"),R.P);R.CD[3]=FMath::Max(0.f,R.CD[3]-12);}
        }
        if(N==0){
            R.Second=Second;R.Turn=Second?0:2.2;
            R.TimeOf(TEXT("drive"))=1.34;
            if(Second)R.Ammo=FMath::Min(R.Cap,R.Ammo+2);
            if(R.Has(TEXT("FA2")))Effect(TEXT("ignite"),R.P);
            if(R.Has(TEXT("PQ"))||R.Has(TEXT("PA2")))Effect(TEXT("gel"),R.P);
            if(R.Has(TEXT("FQ")))Effect(TEXT("torch"),R.P);
            if(R.Has(TEXT("MQ"))||R.Has(TEXT("WQ"))||(Second&&R.Has(TEXT("GB")))||R.Has(TEXT("MZ")))Effect(TEXT("siphon"),R.P);
            if(R.Has(TEXT("MZ")))R.CD[1]=FMath::Max(0.f,R.CD[1]-R.Has(TEXT("MZ")));
            if(Second&&R.Has(TEXT("JP")))for(auto& Z:R.Fields)if(Z.Name==TEXT("gel")&&FVector::Dist2D(R.P,Z.P)<670){Z.Left=0;R.TimeOf(TEXT("pop"))=.17;break;}
            if(R.TimeOf(TEXT("pop"))>0)Effect(TEXT("rot"),R.P);
        }
        if(N==1){
            if(R.Has(TEXT("D0")))Zone(TEXT("buoy"),R.P,R.Aim,7);
            if(R.Has(TEXT("PE")))Effect(TEXT("spore"),R.P);
            if(R.Has(TEXT("FE")))Effect(TEXT("ignite"),R.P+R.Aim*340);
            if(R.Has(TEXT("IB2")))Effect(TEXT("frost"),R.P+R.Aim*280);
            if(R.Has(TEXT("WE")))Effect(TEXT("bore"),R.P);
            if(R.Has(TEXT("HE"))){Effect(TEXT("guard"),R.P);Effect(TEXT("hammer"),R.P);}
            if(R.Has(TEXT("RE"))){
                int Count=0;
                for(auto& T:R.Enemies)if((T.P-R.P).GetSafeNormal2D().Dot(R.Aim)>.78&&FVector::Dist2D(T.P,R.P)<1390){Hit(T,60,R.Element,false);Count++;}
                for(int i=-3;i<=3;i++)Zone(TEXT("stream"),R.P+FVector(0,0,118),R.Aim.RotateAngleAxis(i*9,FVector::UpVector),.32);
                R.Ammo=FMath::Min(R.Cap,R.Ammo+Count);if(Count>=3)Effect(TEXT("step"),R.P);
            }
        }
        if(N==2&&R.Has(TEXT("DX")))Effect(TEXT("nightshift"),R.P);
        if(N<3)Event(N==0?(Second?TEXT("turn"):TEXT("q")):N==1?TEXT("e"):TEXT("x"),R.P);
    }
    FVector Center=R.P;

    if(N==0){
        R.DashDir=R.Velocity.IsNearlyZero()?R.Aim.GetSafeNormal2D():R.Velocity.GetSafeNormal2D();
        R.Dash=.31+.09*R.Has(TEXT("MB"))+.08*R.Has(TEXT("MQ"))+.16*R.Has(TEXT("IQ"))+.1*R.Has(TEXT("LQ"));R.Inv=R.Dash+.08;R.Perfect=false;R.Slash=.39;
        Damage+=R.Mod[6]*16;Radius=260;
        Play(TEXT("water_dash"));
    }else if(N==1){
        Play(TEXT("water_control"));R.Slash=.42;R.Inv=.32;
        Center+=R.Aim*265;Radius=585;
        Burst(Center+FVector(0,0,92),R.Element<0?TEXT("DropTube"):Glow[R.Element],60,1140);
    }else if(N==2){
        R.Charge=0;R.Reload=0;R.Ammo=R.Cap;R.Inv=.85;Play(TEXT("ult"));
        if(!R.Duel){
            R.Beam=R.Upgraded?7.5:5.5;Play(TEXT("water_beam"));
            if(R.Upgraded&&R.Element==0)Zone(TEXT("spore"),R.P,R.Aim,7.5,1.8);
            return;
        }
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
        if(N==1&&!R.Duel){
            E.Slow=2.7;
            if(R.Has(TEXT("IE"))){if(E.Ice>0)Hit(E,153,3,false);E.Ice=2.4;}
            if(R.Has(TEXT("LE"))&&!E.Boss)E.P=Slide(E.P,(R.P+R.Aim*210-E.P)*.75);
        }
        if(!N&&R.Has(TEXT("IQ")))E.Ice=1.85;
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
    CountDown(E.Recovery,dt);CountDown(E.Shock,dt);CountDown(E.Stagger,dt);CountDown(E.Wet,dt);CountDown(E.Ice,dt);
    CountDown(E.Flash,dt);CountDown(E.Slow,dt);
    if(E.Burn>0){
        CountDown(E.Burn,dt);CountDown(E.Tick,dt);
        if(E.Tick<=0){E.Tick=.43;Hit(E,9+R.Mod[E.Mark]*2+E.Heat*3,E.Mark,false);}
        if(E.HP<=0)return;
    }
    if((E.Ice>0||E.Shock>0||E.Stagger>0)&&!E.Boss)return;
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
            E.Action=Beat.Area=='O'?2:Beat.Area=='L'?1:E.Combo%2;
            E.Wind=E.Lead=Beat.Lead;E.Blue=Beat.Cue=='B';E.Aim=Dir;E.Start=E.P;
            Play(E.Blue?TEXT("blue_tell"):TEXT("red"),.48);
        }
        CountDown(E.Wind,dt);
        auto& Beat=Pattern.Beats[E.Combo];
        if(E.Wind>.16)E.Aim=Dir;
        if(E.Wind<.24&&Dist>162)E.P=Slide(E.P,E.Aim*dt*710);
        if(E.Wind>0)return;
        E.Recovery=.37f;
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
    Challenge(E,dt,Dist,Dir);
}
void AShiftPilot::Game(float dt)
{
    float Old=R.Charge;
    if(R.Death>0){R.Death+=dt;if(R.Death>=1.63)Defeat(false);return;}
    for(int i=R.Departing.Num()-1;i>=0;i--)if((R.Departing[i].Fade+=dt)>.93)R.Departing.RemoveAtSwap(i);
    if(R.Finale>0){
        CountDown(R.Finale,dt);
        if(!R.Finale){if(R.Pending)Deal(true);else Defeat(true);}
        return;
    }
    float LastDash=R.Dash;
    for(float* T:{&R.Turn,&R.Ready,&R.Recoil,&R.Impact,&R.FloorHit})CountDown(*T,dt);
    for(float* T:{&R.Stun,&R.Dash,&R.Guard,&R.Inv,&R.Slash,&R.Hit,&R.Flash,&R.Fire,&R.Dodge,&R.Notice,&R.Boost,&R.ParryLock,&R.Control,&R.Beam})CountDown(*T,dt);
    for(float& CD:R.CD)CountDown(CD,dt);
    if(R.Transition>0){
        float Prev=R.Transition;CountDown(R.Transition,dt);
        if(Prev>=1.5&&R.Transition<1.5){
            R.Map++;R.Time=0;R.Seen=0;R.Contract=0;R.Night=false;R.Enemies.Reset();R.Gems.Reset();R.Shots.Reset();R.Fields.Reset();R.FX.Reset();R.Departing.Reset();R.Next=.6;R.Outside=0;
            R.P=FVector(0,225,0);R.HP=FMath::Min(R.Max,R.HP+18);Rebuild(FIntPoint(0,0));
        }
        if(R.Transition<=0)Announce(Maps[R.Map]);
        return;
    }
    if(R.Execute>0){CountDown(R.Execute,dt);return;}
    if(R.TimeOf(TEXT("guarded"))>0&&R.TimeOf(TEXT("guarded"))<=dt)R.Shield=FMath::Min(R.Shield,R.Has(TEXT("HA"))?18.f:0.f);
    if(R.NextPulse&&R.TimeOf(TEXT("fuse"))<=0){R.NextPulse--;R.TimeOf(TEXT("fuse"))=.18;Effect(TEXT("arc"),R.P);if(Socket(3)>1)Effect(TEXT("cool"),R.P);}
    if(R.TimeOf(TEXT("twin"))>0&&R.TimeOf(TEXT("twin"))<=dt){
        Zone(TEXT("bore"),R.P,R.TwinDir,1.36);if(Socket(11)>1)Effect(TEXT("spore"),R.P);
    }
    Fields(dt);
    if(LastDash>0&&R.Dash<=0&&R.TimeOf(TEXT("drive"))>0){
        if(Socket(7))Effect(TEXT("lens"),R.P);
        if(R.Second&&Socket(0)>1)Effect(TEXT("crosswake"),R.P);
        if(R.Has(TEXT("LQ")))Effect(TEXT("arc"),R.P);
        if(R.Has(TEXT("WQ")))Effect(TEXT("bore"),R.P);
        if(R.Has(TEXT("PQ")))Effect(TEXT("spore"),R.P);
        if(R.Has(TEXT("FQ")))Effect(TEXT("ember"),R.P-R.DashDir*200);
        if(R.Has(TEXT("IQ")))Effect(TEXT("icicle"),R.P);
        R.TimeOf(TEXT("drive"))=0;R.TimeOf(TEXT("landed"))=.98;
    }
    if(R.Beam>0&&R.Upgraded&&R.TimeOf(TEXT("surge"))<=0){
        R.TimeOf(TEXT("surge"))=R.Element==4?.8:.27;
        if(R.Element==1){if(auto* T=[&]()->FThreat*{FThreat* Found=nullptr;double Best=3.e3;for(auto& T:R.Enemies){FVector D=T.P-R.P;double V=D.Size()*(1.4-D.GetSafeNormal2D().Dot(R.Aim)*R.Zoom);if(T.HP>0&&V<Best){Found=&T;Best=V;}}return Found;}()){Zone(TEXT("arc"),R.P+FVector(0,0,132),T->P+FVector(0,0,90),.29);ArcShock(*T,122,4+R.Has(TEXT("LK")));Hit(*T,142,1,false);}}
        if(R.Element==4)Zone(TEXT("bore"),R.P,R.Aim.GetSafeNormal2D(),1.6,2.16+R.Has(TEXT("WK"))*.6);
    }
    if(!R.Duel&&!R.Ammo&&!R.Reload&&!R.Beam)BeginRefill();
    if(R.Reload>0){
        float PrevWater=R.Reload;
        CountDown(R.Reload,dt/(1.57-.29*R.Has(TEXT("R0"))-.25*(R.TimeOf(TEXT("quick"))>0)));
        if(PrevWater>.739&&R.Reload<=.739)Play(TEXT("click"),.66,.71);
        if(PrevWater>.552&&R.Reload<=.552)Play(TEXT("water_shot_b"),.23,.63);
        if(PrevWater>.221&&R.Reload<=.221)Play(TEXT("water_lock"),.82,.96);
        if(!R.Reload)Refill(false);
    }
    if(R.Stance>=100){R.Stance=0;R.Stun=1.21;R.Guard=0;Play(TEXT("guard_break"));Announce(TEXT("架势崩溃"),1);}
    if(!R.Guarding)CountDown(R.Stance,dt*9);
    FVector Move=R.Stun>0?FVector::ZeroVector:R.Dash>0?R.DashDir*1540:R.Velocity;
    FVector Previous=R.P;
    R.P=Slide(R.P,Move*dt);
    R.Rescue-=dt*1170;R.P.Z=FMath::Max(0.,R.P.Z+R.Rescue*dt);
    if(R.P.Z<=0)R.Rescue=0;
    FVector Delta=R.P-Previous;
    if(Previous.Z>0&&R.P.Z<=0){R.FloorHit=.23;Play(TEXT("concrete_step"),.84,.83);}
    float TravelRate=Delta.Size2D()/FMath::Max(dt,.0001f);
    R.StrideRate=FMath::FInterpTo(R.StrideRate,R.P.Z>2?0.f:FMath::Min(TravelRate,550.f),dt,15.f);
    if(TravelRate>5&&R.P.Z<3){
        R.FootDir=Delta.GetSafeNormal2D().RotateAngleAxis(90-Yaw,FVector::UpVector);
        R.StrideLength=FMath::Lerp(144.f,263.f,FMath::SmoothStep(163.f,465.f,TravelRate));
        int Prev=int(Walk*2);Walk+=FMath::Min(.13f,float(Delta.Size2D()/R.StrideLength));
        if(int(Walk*2)!=Prev&&!R.Dash)Play(R.Map?TEXT("concrete_step"):TEXT("grate_step"),.38,FMath::FRandRange(.88,1.11));
    }
    FIntPoint Cell(FMath::RoundToInt(R.P.X/800),FMath::RoundToInt(R.P.Y/1600));
    if(FMath::Abs(Cell.X-Tile.X)>=2||Cell.Y!=Tile.Y)Rebuild(Cell);
    R.Total+=dt;R.Time+=dt;
    if(!R.Duel){
        Salvage(dt);if(Page==EShiftPage::Cores)return;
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
        FVector OldPosition=E.P;
        Think(E,dt);
        float Travel=FVector::Dist2D(E.P,OldPosition);
        E.Stride+=FMath::Min(.6f,Travel*(E.Boss?.046f:.068f));
        E.Motion=FMath::FInterpTo(E.Motion,Travel>.02f?1.f:0.f,dt,12.f);
        if(R.Beam>0){
            FVector Start=R.P+FVector(0,0,131);
            float Dist=FMath::PointDistToSegment(E.P+FVector(0,0,89*E.Size),Start,Start+R.Aim*4450);
            if(Dist<126*E.Size&&(!R.Upgraded||R.Has(TEXT("OX"))))Hit(E,dt*(R.Has(TEXT("OX"))&&R.Zoom>.8?875:454),R.Element,false);
            if(R.Upgraded&&R.Element==2){
                auto V=FRotator(0,Clock*198,0).Vector()*1010;
                if(FMath::PointDistToSegment(E.P,R.P-V,R.P+V)<236){E.Mark=2;E.Burn=4;Hit(E,dt*1340,2,false);}
            }
            if(R.Upgraded&&R.Element==3&&FVector::Dist2D(E.P,R.P)<784){
                E.Slow=1.4;E.Ice=.49;
                if(R.Beam<.26||R.Has(TEXT("IK"))){Hit(E,dt*(R.Beam<.26?1930:155),3,false);}
                Hit(E,dt*195,3,false);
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
                const float Range=FVector::Dist2D(E.P,R.P);
                bool Critical=B.Focus&&FMath::PointDistToSegment(Target+FVector(0,0,31),Last,B.P)<68;
                float Power=B.Damage*(Critical&&R.Has(TEXT("OA"))?1.62:1);
                if(B.Focus&&R.Has(TEXT("LB2")))R.Circuit++;
                if(B.Focus&&R.Has(TEXT("WA2"))&&B.Victims.Num()>1)Power*=1.56;
                if(B.Victims.Num()>1&&R.Has(TEXT("JW")))for(auto& Z:R.Fields)if(Z.Name==TEXT("buoy")&&FMath::PointDistToSegment(Z.P,R.P,E.P)<284){Power*=1.57;break;}
                if(E.DroneHits>=2&&R.Has(TEXT("DK"))){E.DroneHits=0;Power+=87;Effect(TEXT("hammer"),E.P);}
                if(B.Power){
                    if(R.Has(TEXT("RK")))Power+=55;
                    if(R.Has(TEXT("JL")))ArcShock(E,68,4);
                    if(int Rank=R.Has(TEXT("RZ")))for(auto& T:R.Enemies)if(FVector::Dist(T.P,E.P)<274+102*Rank)Hit(T,65,R.Element,false);
                }
                if(Socket(10)&&((++E.ArcCount%3)==0||(Socket(10)>1&&B.Focus)))ArcShock(E,93,2);
                if((B.Last&&Socket(4))||(B.Power&&Socket(4)>1)){
                    Effect(TEXT("hammer"),E.P);if(Socket(4)>1)Effect(TEXT("ember"),E.P);
                }
                if(B.Focus){
                    if(Socket(7)>1)Effect(TEXT("step"),R.P);
                    if(Socket(2)){
                        int Count=Socket(2)*2;for(auto& T:R.Enemies)if(&T!=&E&&FVector::Dist(T.P,E.P)<851&&Count>0){
                            Count--;Hit(T,55,3,false);T.Slow=1.6;if(Socket(2)>1)T.Ice=1.67;
                            Zone(TEXT("trace"),E.P+FVector(0,0,82),T.P+FVector(0,0,86),.22);
                        }
                    }
                    Event(TEXT("scope"),E.P);
                    if(R.Has(TEXT("OZ"))){Effect(TEXT("siphon"),E.P);Effect(TEXT("charge"),E.P);}
                    if(Critical&&R.Has(TEXT("OK")))Effect(TEXT("pierce"),R.P);
                    if(E.Ice>0&&R.Has(TEXT("IA2")))Effect(TEXT("icicle"),R.P);
                    if(E.Ice>0&&R.Has(TEXT("JI")))ArcShock(E,49,1);
                }
                if(Range<500)Event(TEXT("close"),E.P);
                if(Range>1000)Event(TEXT("far"),E.P);
                if(B.Last)Event(TEXT("last"),E.P);
                if(R.HP<R.Max*.4)Event(TEXT("low"),E.P);
                Hit(E,Power,R.Element);
                if(B.Pierce--<=0){B.Left=0;break;}
            }
        }
        if(B.Left<=0){if(!B.Foe&&R.Element==0&&B.Victims.IsEmpty())Effect(TEXT("gel"),B.P);R.Shots.RemoveAtSwap(i);}
    }
    for(int i=R.FX.Num()-1;i>=0;i--){auto& V=R.FX[i];V.P+=dt*V.V;V.V.Z-=dt*830;V.Left-=dt;if(V.Left<=0)R.FX.RemoveAtSwap(i);}
    for(int i=R.Notes.Num()-1;i>=0;i--){auto& N=R.Notes[i];N.P.Z+=dt*104;N.Left-=dt;if(N.Left<=0)R.Notes.RemoveAtSwap(i);}
    if(R.HP<=0){R.Death=.01;First=false;Play(TEXT("guard_break"));return;}
    for(int i=R.Enemies.Num()-1;i>=0;i--){
        auto E=R.Enemies[i];
        if(E.HP>0){
            if(!E.Boss&&!E.Elite&&FVector::Dist2D(R.P,E.P)>3820)R.Enemies.RemoveAtSwap(i);
            continue;
        }
        R.Kills++;R.Enemies.RemoveAtSwap(i);
        E.Fade=.001;E.Aim=(E.P-R.P).GetSafeNormal2D();E.Wind=0;E.Flash=0;
        E.Action=R.Duel?R.Round:0;R.Departing.Add(E);
        Zone(TEXT("splash"),E.P+FVector(0,0,73),{},.52,R.Element<0?4:R.Element);
        Burst(E.P+FVector(0,0,73),TEXT("DropTube"),17,270);Play(TEXT("sludge_pop"));
        if(E.Boss){
            PhysicsBurst(E.P+FVector(0,0,110),13);
            if((!R.Duel&&R.Map==2)||(R.Duel&&R.Round==6)){R.Pending=false;R.Finale=1.33;return;}
            if(R.Duel){R.Round++;R.HP=FMath::Min(R.Max,R.HP+29);R.Next=2;R.Stance=0;}
            else{R.Pending=true;R.Finale=1.17;return;}
        }else{
            if(R.Gems.Num()>124)R.Gems.RemoveAt(0);
            if(E.Elite&&R.Contract==2){Reward();return;}
            auto Pt=E.P;Pt.Z=28;R.Gems.Add(Pt);R.Charge=FMath::Min(100.f,R.Charge+4);
        }
    }
    for(int i=R.Gems.Num()-1;i>=0;i--){
        auto& P=R.Gems[i];float Dist=FVector::Dist(R.P,P);
        if(Dist<445+202*R.Has(TEXT("G0"))+R.Has(TEXT("MZ"))*58||R.TimeOf(TEXT("magnet"))>0)P=FMath::VInterpConstantTo(P,R.P,dt,1180);
        if(Dist<72){
            R.XP+=4+R.Map;R.Gems.RemoveAtSwap(i);
            R.SalvageXP+=4+R.Map;
            if(R.SalvageXP>=18){
                R.SalvageXP-=18;if(Socket(9)>1)R.Dodge=0;
                if(Socket(1)){Effect(TEXT("drone"),R.P);if(Socket(1)>1)R.TimeOf(TEXT("strong"))=8;}
            }
            R.Cells+=4+R.Map;R.Pickups++;
            if(R.Cells>=12){R.Cells-=12;Event(TEXT("pick"),R.P);}
            if(R.Has(TEXT("GA"))&&R.Pickups%3==0&&R.Refilled<6){R.Refilled++;R.Ammo=FMath::Min(R.Cap,R.Ammo+1);}
            if(R.Has(TEXT("G0"))&&R.Pickups%24==0)R.HP=FMath::Min(R.Max,R.HP+7);
            if(R.Has(TEXT("GK"))&&R.Pickups%5==0)Effect(TEXT("stride"),R.P);
            if(R.Has(TEXT("GZ"))&&R.Pickups%6==0)for(int j=0;j<R.Has(TEXT("GZ"));j++)Effect(TEXT("spark"),R.P);
            Play(TEXT("xp_pickup"),.45,.78+.57*R.XP/R.Need);
        }
    }
    if(R.Charge>=100&&Old<100){R.Ready=1.1;Play(TEXT("ult_ready"));Announce(TEXT("X   就绪"),1.6);}
    if(R.XP>=R.Need){R.Level++;R.XP-=R.Need;R.Need+=5;Deal();}
}
