#include "ShiftMode.h"

void AShiftPilot::Zone(const FString& Name,FVector P,FVector Dir,float Life,float Size){
    if(R.Fields.Num()<164)R.Fields.Add({Name,P,Dir,Life,Life,0,Size});
}
static FThreat* Nearest(FRun& R,FVector P,float Range,bool Aim=false){
    FThreat* Target=nullptr;
    for(auto& E:R.Enemies){
        if(E.HP<=0)continue;
        float D=FVector::Dist(P,E.P);
        if(Aim)D*=1.6f-FVector::DotProduct((E.P-R.P).GetSafeNormal2D(),R.Aim);
        if(D<Range){Range=D;Target=&E;}
    }
    return Target;
}
void AShiftPilot::ArcShock(FThreat& Initial,float Damage,int Count){
    FVector From=Initial.P;
    TArray<int> Seen;
    Seen.Add(Initial.Serial);
    Initial.Shock=.33;
    for(int i=0;i<Count;i++){
        float Range=R.Has(TEXT("LA"))?837:581;
        FThreat* Next=nullptr;
        for(auto& E:R.Enemies)if(E.HP>0&&!Seen.Contains(E.Serial)){
            float D=FVector::Distance(From,E.P);
            if(R.Has(TEXT("LA2")))D=FMath::Min<double>(D,FVector::Distance(R.P,E.P));
            if(D<Range){Next=&E;Range=D;}
        }
        if(!Next){
            if(!i)Hit(Initial,Damage*(1+R.Has(TEXT("LB"))),1,false);
            break;
        }
        Next->Shock=.35;
        Zone(TEXT("arc"),From+FVector(0,0,89),Next->P+FVector(0,0,89),.21);
        Hit(*Next,Damage*(Next->Wet>0?1.6:1),1,false);
        From=Next->P;Seen.Add(Next->Serial);
    }
}
void AShiftPilot::Effect(const FString& Name,FVector P){
    auto Is=[&](const TCHAR* K){return Name==K;};
    if(Is(TEXT("feed"))){R.Ammo=FMath::Min(R.Cap,R.Ammo+3);return;}
    if(Is(TEXT("guard"))){R.Shield=FMath::Min(48.f,R.Shield+13);R.TimeOf(TEXT("guarded"))=6;return;}
    if(Is(TEXT("brace"))){R.HP=FMath::Min(R.Max,R.HP+FMath::Min(8.f,.6f*R.LastLoss));R.LastLoss=0;return;}
    if(Is(TEXT("lens"))){R.TimeOf(TEXT("focus"))=8;return;}
    if(Is(TEXT("step"))||Is(TEXT("cool"))){float& V=R.CD[Is(TEXT("step"))?0:1];V=FMath::Max(0.f,V-2);return;}
    if(Is(TEXT("stride"))){R.TimeOf(TEXT("sprint"))=3;return;}
    if(Is(TEXT("charge"))){R.Charge=FMath::Min(100.f,R.Charge+12);return;}
    if(Is(TEXT("siphon"))){R.TimeOf(TEXT("magnet"))=1.6;return;}
    if(Is(TEXT("gel"))){P.Z=5;Zone(Name,P,{},R.Has(TEXT("PK"))?6:4,1+.38*R.Has(TEXT("PA"))+.19*R.Has(TEXT("PK")));return;}
    if(Is(TEXT("torch"))){P.Z=5;Zone(Name,P,{},3);return;}
    if(Is(TEXT("spore"))||Is(TEXT("hatch"))){
        FVector Points[2];int N=0;
        if(Is(TEXT("hatch")))for(auto& Z:R.Fields)if(N<2&&Z.Name==TEXT("gel")&&FVector::Dist(P,Z.P)<940){Points[N++]=Z.P;Z.Left=0;}
        Zone(TEXT("spore"),P,R.Aim,4);
        for(int j=0;j<N;j++)Zone(TEXT("spore"),Points[j],R.Aim,4);
        return;
    }
    if(Is(TEXT("storm"))||Is(TEXT("iceguard"))||Is(TEXT("drone"))||Is(TEXT("nightshift"))){
        Zone(Is(TEXT("nightshift"))?TEXT("drone"):Name,R.P,{},Is(TEXT("storm"))?4:Is(TEXT("iceguard"))?3:Is(TEXT("nightshift"))?6:4);
        return;
    }
    if(Is(TEXT("bore"))||Is(TEXT("crosswake"))){
        for(int s:{-1,1})if(s==1||Is(TEXT("crosswake")))Zone(TEXT("bore"),P,R.Aim.GetSafeNormal2D().RotateAngleAxis(Is(TEXT("bore"))?0:41*s,FVector::UpVector),1.35);
        return;
    }
    if(Is(TEXT("arc"))||Is(TEXT("spark"))||Is(TEXT("harpoon"))||Is(TEXT("fireline"))){
        if(auto* T=Nearest(R,P,1500,true)){
            Zone(TEXT("arc"),P+FVector(0,0,94),T->P+FVector(0,0,85),.22);
            if(Is(TEXT("harpoon"))&&!T->Boss)T->P=Slide(T->P,(R.P-T->P)*.64);
            else if(Is(TEXT("fireline"))){FVector Pt=T->P;for(auto& E:R.Enemies)if(FVector::Dist(E.P,Pt)<740){E.Mark=2;E.Burn=4;Hit(E,60,2,false);Pt=E.P;}}
            else{T->Shock=.44;if(Is(TEXT("arc")))ArcShock(*T,49,3);}
            Hit(*T,50,1,false);
        }
        return;
    }
    if(Is(TEXT("mirror"))){
        for(auto& B:R.Shots)if(B.Foe&&FVector::Dist(R.P,B.P)<680)B.Left=0;
        Effect(TEXT("icicle"),R.P);return;
    }
    bool Ray=Is(TEXT("pierce"))||Is(TEXT("icicle"));
    int El=Is(TEXT("infect"))||Is(TEXT("rot"))?0:Is(TEXT("coil"))?1:Is(TEXT("ignite"))||Is(TEXT("ember"))?2:Is(TEXT("fracture"))||Is(TEXT("frost"))||Is(TEXT("icicle"))?3:4;
    if(Ray)Zone(TEXT("stream"),R.P+FVector(0,0,119),R.Aim,.26);
    else Zone(TEXT("splash"),P+FVector(0,0,45),{},.49,El);
    for(auto& E:R.Enemies){
        if(E.HP<=0)continue;
        if(Ray?FMath::PointDistToSegment(E.P,R.P,R.P+R.Aim*1900)>157:FVector::Distance(E.P,P)>580)continue;
        float Damage=36;
        if(El==0||El==2){
            if((Is(TEXT("rot"))||Is(TEXT("ignite")))&&E.Burn>0)Damage=119;
            E.Mark=El;E.Burn=3.5;E.Heat=2;
        }
        if(El==1)E.Shock=.35;
        if(El==3){
            E.Slow=2.4;
            if(Is(TEXT("fracture"))&&E.Ice>0){E.Ice=0;E.Chill=0;Damage=145;}
            else if(++E.Chill>=3)E.Ice=1.45;
        }
        if(Is(TEXT("wet")))E.Wet=4;
        if(!E.Boss&&(Is(TEXT("tow"))||Is(TEXT("hammer"))||Is(TEXT("coil")))){
            E.P=Slide(E.P,(E.P-P).GetSafeNormal2D()*(Is(TEXT("tow"))?-166:145));E.Stagger=.27;
        }
        Hit(E,Damage,El,false);
    }
}

void AShiftPilot::Fields(float dt){
    for(auto& V:R.Timers)V.Value=FMath::Max(0.f,V.Value-dt);
    if(!R.Duel&&R.Has(TEXT("HA"))&&R.Shield<=0&&!R.TimeOf(TEXT("shield"))){
        R.Shield=18;if(R.Has(TEXT("HK"))&&R.HP<R.Max*.5)R.HP+=8;
        Play(TEXT("water_lock"),.3);
    }
    // Effects may add more fields. Update a snapshot and write it back by index.
    for(int i=R.Fields.Num()-1;i>=0;i--){
        FShiftZone Z=R.Fields[i];Z.Left-=dt;Z.Tick-=dt;
        bool Pulse=Z.Tick<=0;
        if(Pulse)Z.Tick=.32;
        auto Is=[&](const TCHAR* K){return Z.Name==K;};
        if(Is(TEXT("gel"))||Is(TEXT("torch"))){
            if(Pulse)for(auto& E:R.Enemies)if(FVector::Dist2D(E.P,Z.P)<153*Z.Size&&E.P.Z<117){
                E.Mark=Is(TEXT("gel"))?0:2;E.Burn=2.7;
                if(!E.Mark&&R.Has(TEXT("PB")))E.Slow=1.55;
                if(E.Mark||R.Has(TEXT("PB2")))E.Heat=FMath::Min(5,E.Heat+1);
                Hit(E,13+E.Heat*3,E.Mark,false);
            }
        }else if(Is(TEXT("spore"))){
            if(auto* T=Nearest(R,Z.P,2850)){
                Z.P=FMath::VInterpConstantTo(Z.P,T->P,dt,911);
                if(Pulse&&FVector::Dist(T->P,Z.P)<292){Effect(TEXT("infect"),T->P);if(Z.Size>1)Effect(TEXT("gel"),Z.P);}
            }
        }else if(Is(TEXT("drone"))||Is(TEXT("buoy"))){
            if(Is(TEXT("drone")))Z.P=R.P;
            if(Pulse){
                bool Aim=R.Zoom>0&&(R.Has(TEXT("DA"))||Is(TEXT("drone")));
                if(auto* T=Nearest(R,Z.P,Aim?2540:1430,Aim)){
                    FVector P=Z.P+FVector(0,Is(TEXT("drone"))?(int(Z.Left*3)%2?87:-87):0,191);
                    Zone(TEXT("trace"),P,T->P+FVector(0,0,93),.12);
                    Hit(*T,34,R.Element,false);
                    if(++T->DroneHits%2==0&&R.Has(TEXT("DZ")))ArcShock(*T,17,1+R.Has(TEXT("DZ")));
                }
            }
        }else if(Is(TEXT("bore"))){
            Z.P=Z.Left>Z.Life*.5?Z.P+Z.D*dt*1540:FMath::VInterpConstantTo(Z.P,R.P,dt,1900);
            if(Pulse){Z.Tick=.143;for(auto& E:R.Enemies)if(FVector::Dist2D(E.P,Z.P)<202*Z.Size)Hit(E,56*Z.Size,4,false);}
        }else if(Is(TEXT("storm"))&&Pulse){Effect(TEXT("wet"),R.P);Effect(TEXT("arc"),R.P);}
        else if(Is(TEXT("iceguard"))&&Pulse)for(auto& B:R.Shots)if(B.Foe&&FVector::Dist(B.P,R.P)<631){B.Left=0;Effect(TEXT("icicle"),R.P);}
        if(Z.Left<=0)R.Fields.RemoveAtSwap(i);
        else R.Fields[i]=Z;
    }
}

void AShiftPilot::RenderFields(){
    auto Bolt=[&](FVector A,FVector B){
        FVector V=A;
        for(int i=1;i<=8;i++){
            FVector P=FMath::Lerp(A,B,i/8.)+FVector(0,16*FMath::Sin(i*7+Clock*47),19*FMath::Cos(i*5+Clock*33))*(i!=8);
            Line(TEXT("RodSun"),V,P,.046);V=P;
        }
    };
    FVector Up=FVector::UpVector;
    for(auto& Z:R.Fields){
        float T=1-Z.Left/Z.Life;
        auto Is=[&](const TCHAR* K){return Z.Name==K;};
        if(Is(TEXT("gel"))||Is(TEXT("torch"))){
            for(int i=0;i<11;i++){
                auto V=FRotator(0,i*137,0).Vector()*(28+8*i);
                float Size=(1-.38*i/11.f)*Z.Size*FMath::Min(1.f,Z.Left*3);
                Piece(Is(TEXT("gel"))?TEXT("DropLime"):TEXT("DropLava"),Z.P+V*Z.Size,FVector(1.57,1.35,Is(TEXT("gel"))?.32+.1*FMath::Cos(Clock*6+i):1.25+.57*FMath::Cos(i+Clock*13))*Size);
            }
        }else if(Is(TEXT("arc")))Bolt(Z.P,Z.D);
        else if(Is(TEXT("trace")))Line(TEXT("RodTube"),Z.P,Z.D,.038);
        else if(Is(TEXT("spore"))){
            for(int j=0;j<7;j++)Piece(TEXT("DropLime"),Z.P+Up*(100+12*FMath::Sin(Clock*6+j))+FRotator(0,Clock*146+j*137,0).Vector()*20,FVector(.49*Z.Size));
        }else if(Is(TEXT("stream")))Line(TEXT("RodMoon"),Z.P,Z.P+Z.D*1900,.17*(1-T));
        else if(Is(TEXT("buoy"))||Is(TEXT("drone"))){
            for(int s:{-1,1})if(Is(TEXT("drone"))||s==1){
                FVector P=Z.P+FVector(0,Is(TEXT("buoy"))?0:87*s,191+FMath::Sin(Clock*4)*8);
                Piece(TEXT("DropSteel"),P,FVector(.52,.52,.77));Piece(TEXT("DropTube"),P+R.Aim*17,FVector(.31));
                for(int j:{-1,1})Piece(TEXT("DropBrass"),P+Up*18*j,FVector(.57,.57,.1));
            }
        }else if(Is(TEXT("bore"))){
            for(int j=-7;j<=7;j++)Piece(j%2?TEXT("DropMoon"):TEXT("DropTube"),Z.P+Z.D.Cross(Up)*j*25+Up*60,FVector(.51,.62,1.17+.4*FMath::Cos(j+Clock*14))*Z.Size);
        }else if(Is(TEXT("flame"))||Is(TEXT("splash"))){
            bool Flame=Is(TEXT("flame"));
            int N=Flame?25:16;
            for(int i=0;i<N;i++){
                FVector D=FRotator(i*41,i*137,0).Vector();
                FVector P=Flame?Z.P+Z.D*Z.Size*(T*493+i*9)+D*(19+T*96):Z.P+D*(42+T*147);
                Piece(Flame?(i%4?TEXT("DropLava"):TEXT("DropSun")):Shift::Glow[FMath::Clamp(int(Z.Size),0,4)],P,FVector(1,.67,1.17)*(1-T)*(Flame?.89:.14),D.Rotation());
            }
        }
    }
    for(auto& E:R.Enemies){
        FVector P=E.P+Up*E.Size*88;
        if(E.Ice>0||E.Shock>0||E.Burn>0||E.Flash>.02)for(int i=0;i<9;i++){
            float A=Clock*4+i*2.4;
            FVector V=FRotator(0,i*40+Clock*138,0).Vector();
            if(E.Shock>0)Bolt(P+V*E.Size*64,P+V.RotateAngleAxis(40,Up)*E.Size*64+Up*(i%2?38:-31));
            if(E.Ice>0)Piece(TEXT("DropMoon"),P+V*56*E.Size,FVector(.21,.34,1.49)*E.Size,FRotator(i%2?22:-21,i*40,0));
            if(E.Burn>0){
                float Rise=FMath::Frac(A*.43f);
                Piece(E.Mark==0?TEXT("DropLime"):i%3?TEXT("DropLava"):TEXT("DropSun"),P+(V*52+Up*(Rise*136-34))*E.Size,FVector(.46,.42,E.Mark==0?.49:1.23)*(1-Rise)*E.Size);
            }
            if(E.Flash>.02)Line(TEXT("RodTube"),P+V*49,P+V*(56+E.Flash*365)+Up*27,.042);
        }
    }
    if(R.Beam>0&&R.Upgraded){
        if(R.Element==2)for(int i=0;i<60;i++){
            FVector D=FRotator(0,Clock*198-(i%30)*.7+(i>=30?180:0),0).Vector();
            Piece(i%4?TEXT("DropLava"):TEXT("DropSun"),R.P+D*(i%30)*35+Up*(95+26*FMath::Sin(i*4+Clock*13)),FVector(.86,.75,1.37),D.Rotation());
        }
        if(R.Element==3)for(int j=0;j<21;j++){
            auto V=FRotator(0,Clock*167+137*j,0).Vector();
            Piece(TEXT("DropMoon"),R.P+V*(139+27*j)+Up*(119+55*FMath::Sin(Clock*9+j)),FVector(.22,.31,1.24),V.Rotation()+FRotator(43,0,0));
        }
    }
    if(R.Dash>0||R.TimeOf(TEXT("evaded"))>0)for(int i=0;i<19;i++){
        FVector V=R.P-R.DashDir*(14+i*9)+FVector(0,i%2?34:-34,20+(i*19)%108);
        Line(TEXT("RodMoon"),V,V-R.DashDir*(31+i),.054);
    }
}
