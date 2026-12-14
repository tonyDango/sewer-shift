#include "ShiftMode.h"
#include "Kismet/KismetMathLibrary.h"

void AShiftPilot::Parade(FThreat& E,const FVector& P,float Face,float Tilt)
{
    const float Cycle=E.Stride+E.Serial;
    const float Wind=E.Wind>0?1.f-E.Wind/FMath::Max(.01f,E.Lead):0.f;
    const float Load=FMath::SmoothStep(0.f,.62f,Wind)*(1.f-FMath::SmoothStep(.68f,1.f,Wind));
    const float HitTime=Wind>0?FMath::SmoothStep(.68f,1.f,Wind):FMath::SmoothStep(.0f,.32f,E.Recovery);
    const float WalkWeight=E.Motion;
    const float Bob=FMath::Sin(Cycle)*WalkWeight;
    auto Attach=[&](const FString& Mesh,FVector Pivot,FRotator Pose,FVector Offset=FVector::ZeroVector){
        FQuat Rot=FRotator(0,Face-90,0).Quaternion();
        float Collapse=FMath::SmoothStep(.0f,.69f,E.Fade);
        float Scale=E.Size*(1-FMath::SmoothStep(.38f,.93f,E.Fade));
        FQuat Fall=FQuat(FVector::RightVector,Collapse*.57)*FQuat(FVector::ForwardVector,Collapse*1.43);
        Piece(Mesh,P+Rot.RotateVector(Fall.RotateVector(Pivot+Offset)*Scale)+FVector(0,0,33*Collapse*Scale),FVector(Scale),(Rot*Fall*Pose.Quaternion()).Rotator());
    };
    if(E.Boss){
        const int Rank=R.Duel?(E.Fade>0?E.Action:R.Round):R.Map==0?0:R.Map==1?3:6;
        const FString Key=FString::Printf(TEXT("Captain%d"),Rank);
        float Lift=FMath::Abs(Bob)*4+1.25f*FMath::Sin(Clock*3)-Load*7+(E.Stun>0?-15:0);
        float Twist=R.Duel?((E.Combo%2)?1:-1):E.Action%2?1:-1;
        const float Slash=Twist*(29*Load-37*HitTime);
        FRotator BodyPose(0,Slash,Tilt+11*Load-13*HitTime);
        FVector Offset=FVector(0,0,Lift)+FVector(0,0,100)-BodyPose.RotateVector(FVector(0,0,100));
        Attach(Key,FVector::ZeroVector,BodyPose,Offset);
        Attach(Key+TEXT("Cape"),BodyPose.RotateVector(FVector(0,-3,143)),FRotator(0,Slash,-13-25*WalkWeight-13*HitTime+5*FMath::Sin(Clock*5)),Offset);
        for(int s:{-1,1}){
            float Rise=s==1?102*Load+49*HitTime:33*Load+81*HitTime;
            float Fan=(E.Action==2?68:20)*Load+(s==1?31:16);
            if(E.Stun>0){Rise=-16;Fan=16;}
            auto Angle=FRotator(-s*Fan,Slash*.8f,-Rise+s*Bob*19);
            Attach(Key+(s==1?TEXT("R"):TEXT("L")),BodyPose.RotateVector(FVector(31*s,0,134)),Angle,Offset);
            Attach(Key+TEXT("Boot"),FVector(14*s,-s*(5+HitTime*14),88+FMath::Max(0.f,s*Bob)*9),
                FRotator(-5*s,s*7,-s*(17*Bob+8*Load)));
            if(!R.Duel&&R.Map==1){
                FRotator Spread(16*s+12*s*FMath::Sin(Clock*4),0,0);
                Attach(s>0?TEXT("Wing2R"):TEXT("Wing2L"),FVector(s*26,-14,141),Spread,Offset);
            }
        }
        return;
    }
    bool Bird=E.Kind==2||E.Kind==3;
    float Flight=FMath::Sin(Clock*(E.Slow>0?2:7.5)+E.Serial);
    const float Jump=E.Kind%2?4*HitTime:17*HitTime;
    FVector Shift(0,0,(Bird?Flight*6:3*FMath::Abs(Bob))-5*Load+Jump);
    auto Match=FRotator(Bob*3,0,Tilt+10*Load-9*HitTime);
    Shift+=FVector(0,0,59)-Match.RotateVector(FVector(0,0,59));
    Attach(FString::Printf(TEXT("Creature%d"),E.Kind),FVector::ZeroVector,Match,Shift);
    for(int s:{-1,1}){
        if(Bird){
            Attach(FString::Printf(TEXT("Wing%d%s"),E.Kind,s<0?TEXT("L"):TEXT("R")),
                FVector(s*24,0,78),FRotator(s*(Flight*35-18+Load*19),0,0),Shift);
        }else for(int j=0;j<2;j++){
            float Stride=(j==0?1:-1)*s*Bob;
            Attach(FString::Printf(TEXT("Paw%d%d"),E.Kind,j),FVector(s*19,j==0?24:-36,49+FMath::Max(0.f,Stride*9)+Jump),
                FRotator(0,0,27*Stride+(j==0?-1:1)*21*HitTime));
        }
    }
}

void AShiftPilot::Challenge(FThreat& E,float dt,float Dist,const FVector& Dir)
{
    // A fixed score per act. The encore adds a response after the familiar opener.
    enum { Fan, Rush, Wave, Cross, Volley, Dive, Sweep, Crown };
    static constexpr int Songs[][9]={
        {Fan,Rush,Wave,Fan,Cross,Rush,Fan,Wave,Sweep},
        {Cross,Dive,Volley,Sweep,Fan,Dive,Wave,Volley,Crown},
        {Rush,Sweep,Wave,Cross,Crown,Dive,Volley,Rush,Crown}};
    const int Act=R.Map;
    bool Hard=E.HP<.48f*E.Max;
    const bool Close=E.Kind%2==0;
    bool Bird=Act==1;
    const float Reach=E.Boss?1580:Close?328+Act*44:1050;
    if(E.Wind<=0){
        if(E.Rest<=0&&Dist<Reach){
            E.Action=E.Boss?Songs[Act][E.Move%(Hard?9:6)]:E.Kind==0?Rush:E.Kind==1?Fan:E.Kind==2?Dive:E.Kind==3?Cross:E.Kind==4?Rush:Wave;
            const float Anticipate[]={.81f,.88f,1.02f,.73f,.97f,1.12f,.79f,1.29f};
            E.Wind=E.Lead=Anticipate[E.Action]*(E.Boss?(Hard?.93f:1.f):.78f);
            E.Aim=Dir;E.Start=E.P;
            if(E.Boss)Play(TEXT("seismic_windup"),.61f,1.12f-.07f*Act);
            return;
        }
        const float Stand=E.Boss?437:Close?121:521;
        if(Dist>Stand||Bird||(!Close&&Dist<295)){
            float Angle=Dist<Stand?(Bird?90.f:152.f):E.Boss?0.f:12.f;
            FVector Delta=Dir.RotateAngleAxis(E.Serial%2?Angle:-Angle,FVector::UpVector)*dt*E.Speed;
            auto To=Slide(E.P,Delta);
            if(FVector::Dist2D(To,E.P)<Delta.Size()*.4)To=Slide(E.P,Delta.RotateAngleAxis(67,FVector::UpVector));
            E.P=To;
        }
        return;
    }
    float Before=E.Wind;
    E.Wind=FMath::Max(0.f,E.Wind-dt);
    const int A=E.Action;
    bool Charge=A==Rush||A==Dive;
    if(E.Wind>E.Lead*.52f)E.Aim=Dir;
    if(Charge&&E.Wind<E.Lead*.34f){
        float speed=E.Boss?(A==Dive?2810:1990):(A==Dive?1910:1320);
        E.P=Slide(E.P,E.Aim*dt*speed,36);
        if(A==Dive)E.P.Z=FMath::Lerp(0.,E.Start.Z,double(E.Wind/(E.Lead*.34f)));
        if(FVector::Dist2D(R.P,E.P)<(E.Boss?155:109)&&R.P.Z<96&&E.P.Z<140)Take(E.Boss?19+Act*4:9+Act*2);
    }
    auto Send=[&](int N,float Angle,float Spacing,float Speed,bool Ground=false,float Height=0.f){
        FVector Point=E.P+FVector(0,0,104*E.Size+Height);
        if(Ground)Point.Z=44;
        FVector Aim=Ground?E.Aim:(E.Aim*FMath::Max(120.f,Dist)+FVector(0,0,81+R.P.Z-Point.Z)).GetSafeNormal();
        for(int i=0;i<N;i++){
            FShot Ball;Ball.P=Point;Ball.Foe=true;Ball.Size=E.Boss?.395f:.252f;
            Ball.Damage=E.Boss?14+Act*4:8+Act*2;
            Ball.V=Aim.RotateAngleAxis(Angle+(i-(N-1)*.5f)*Spacing,FVector::UpVector)*Speed;
            Ball.Left=4.3;R.Shots.Add(Ball);
        }
    };
    auto Pass=[&](float Cut){return Before/E.Lead>Cut&&E.Wind/E.Lead<=Cut;};
    if(A==Volley||A==Sweep||A==Crown)for(int n=0;n<4;n++){
        if(Pass(.60f-.15f*n)){
            if(A==Volley)Send(3,-12+8*n,17,595+n*63,false,36*n);
            if(A==Sweep)Send(5,-39+22*n,8,571,true);
            if(A==Crown)Send(9,10*n,40,386+n*24,true);
            Play(TEXT("water_shot_b"),.27f,.9f+.12f*n);
        }
    }
    if(E.Wind>0)return;
    E.Recovery=.36f;
    if(A==Wave||A==Dive||A==Crown){
        int N=E.Boss?16+Act*3:10;
        Send(N,0,360.f/N,394+Act*53,true);
        Play(TEXT("seismic_impact"),E.Boss?.85f:.39f);
        if(E.Boss)PhysicsBurst(E.P+FVector(0,0,40),5);
    }
    if(A==Cross){
        Send(E.Boss?6:2,0,16,545);Send(E.Boss?5:1,0,16,386);
    }
    if(A==Fan||A==Volley)Send(E.Boss?7:3,0,11,572+Act*55);
    if(A==Rush&&E.Boss)Send(5,0,21,498,true);
    if(E.Boss&&Hard&&A!=Crown)Send(3,0,27,705);
    if(Dist<117*E.Size&&R.P.Z<83&&E.P.Z<117)Take(E.Boss?21+Act*4:10+Act);
    E.Move++;
    E.Rest=E.Boss?(Hard?.96f:1.36f)-.102f*Act:Close?1.21f:2.66f;
}
