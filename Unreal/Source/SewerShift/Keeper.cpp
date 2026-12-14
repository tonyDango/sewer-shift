#include "ShiftMode.h"
#include "Components/PoseableMeshComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"

namespace {
struct FEntryPose {float Time,Yaw; FVector Offset,Chest,Head,Hands[2],Feet[2];};
#include "Performance.inl"
static FEntryPose InterpolateEntry(int Index,float Time,float& W){
    const auto& Keys=ArrivalKeys[Index];
    W=1-FMath::SmoothStep(Keys.Last().Time,Keys.Last().Time+.48f,Time);
    int I=1;while(I<Keys.Num()-1&&Time>Keys[I].Time)I++;
    auto A=Keys[I-1],B=Keys[I];
    const float T=FMath::SmoothStep(A.Time,B.Time,Time);
    A.Yaw=FMath::Lerp(A.Yaw,B.Yaw,T);
    A.Yaw=FMath::UnwindDegrees(A.Yaw)*W;
    A.Offset=FMath::Lerp(A.Offset,B.Offset,T)*W;
    A.Chest=FMath::Lerp(A.Chest,B.Chest,T)*W;
    A.Head=FMath::Lerp(A.Head,B.Head,T)*W;
    for(int j:{0,1}){
        A.Hands[j]=FMath::Lerp(A.Hands[j],B.Hands[j],T);
        A.Feet[j]=FMath::Lerp(A.Feet[j],B.Feet[j],T);
    }
    return A;
}
static void TwoLink(FVector Target,FVector Pole,double Upper,double Lower,FQuat& Parent,FQuat& Child){
    double Length=FMath::Clamp(Target.Size(),FMath::Abs(Upper-Lower)+1,Upper+Lower-.04);
    FVector Axis=Target.GetSafeNormal();
    FVector Out=(Pole-Axis*Pole.Dot(Axis)).GetSafeNormal();
    double Along=(Upper*Upper-Lower*Lower+Length*Length)/(2*Length);
    FVector Elbow=Axis*Along+Out*FMath::Sqrt(FMath::Max(0.,Upper*Upper-Along*Along));
    Parent=FQuat::FindBetweenNormals(-FVector::UpVector,Elbow.GetSafeNormal());
    Child=FQuat::FindBetweenNormals(-FVector::UpVector,(Axis*Length-Elbow).GetSafeNormal());
}
// Hand and prop targets are in the same fitted rig space. The flask only
// transfers between sockets while both hands are in contact with it.
struct FCarryPose {
    FVector Main,Support,Bottle;
    FQuat Body,Flask;
    float Reach,Grip,Scale;
};
static FCarryPose Carry(const AShiftPilot& A){
    auto& R=A.R;
    float T=1-R.Reload;
    auto Phase=[&](float a,float b){return FMath::SmoothStep(a,b,T);};
    float Lift=Phase(.01,.26)-Phase(.74,.966);
    float Reach=Phase(.03,.254)-Phase(.829,.975);
    float Release=Phase(.27,.36)-Phase(.66,.778);
    float Sweep=Phase(.335,.50)-Phase(.505,.706);
    float Twist=Phase(.25,.318)-Phase(.744,.825);
    float Seat=(Phase(.714,.782)-Phase(.788,.865))+.68*FMath::Sin(R.Timers.FindRef(TEXT("click"))/.24*PI);
    float Recoil=1-R.Recoil/.21f;
    float Impulse=FMath::SmoothStep(0.f,.16f,Recoil)-FMath::SmoothStep(.16f,.67f,Recoil);
    float Bounce=FMath::SmoothStep(.41f,.71f,Recoil)-FMath::SmoothStep(.71f,1.f,Recoil);
    float Kick=Impulse-.21f*Bounce;
    float Power=R.Beam>0?.38+.08*FMath::Sin(A.Clock*43):0;
    float Bob=FMath::Clamp(R.StrideRate/410.f,0.f,1.f)*(1-R.Zoom*.82f);
    float Breathe=(1-R.Zoom*.88f)*FMath::Sin(A.Clock*2.26f);
    float Drift=FMath::Clamp(R.ViewLag.X,-3.,3.);
    float Walk=A.Walk*2*PI;
    float Damage=FMath::Sin(R.Hit/.45*PI);
    float Press=FMath::Sin(R.Slash/.43*PI);
    float Drop=FMath::Sin(FMath::Min(R.Dash/.39f,1.f)*PI);
    float S=A.First?.83f:1.f;
    float Aim=A.First?0:FMath::Clamp(A.Pitch,-48.f,41.f);
    FCarryPose Out;
    Out.Scale=S;Out.Reach=Reach;Out.Grip=Phase(.19,.273)-Phase(.79,.87);
    Out.Main=FVector(-22+R.Zoom*14+Lift*2+Drift*.48+Bob*1.47*FMath::Sin(Walk)+Damage*4,
        42+3*Lift-4*Kick+Bob*FMath::Sin(Walk*2)-4*Drop-3*Press,
        (A.First?185:177)+R.Zoom*2+Lift*8+Breathe*.41-R.ViewLag.Y*.36+2*Kick-2*Seat+28*FMath::Sin(FMath::DegreesToRadians(Aim))+
        Bob*1.58*FMath::Cos(2*Walk)-Damage*6-Press*3-10*Drop);
    auto Q=[](double Roll,double Pitch,double Yaw){
        return FQuat(FVector::UpVector,FMath::DegreesToRadians(-Yaw))*FQuat(FVector::ForwardVector,FMath::DegreesToRadians(Pitch))*FQuat(FVector::RightVector,FMath::DegreesToRadians(Roll));
    };
    Out.Body=Q(-12+7*R.Zoom+Lift*56+3*Seat+3*Bob*FMath::Sin(Walk)+9*Damage+14*Press,
        Aim+4+12*Lift+5.7*Kick+Power-2.5*Seat-7*Drop+1.4*Bob*FMath::Cos(2*Walk),
        6-4*R.Zoom+3*Lift+Drift*.32+.72*Bob*FMath::Cos(Walk)+2*Kick);
    Out.Flask=Q(0,8*Sweep,32*Sweep)*Out.Body*Q(12*Twist,-4*Sweep,0);
    Out.Bottle=Out.Main+Out.Body.RotateVector(FVector(0,0,23.4*S+8*Release))+FVector(21*Sweep,6*Sweep,-2*Sweep);
    const FVector Normal=Out.Main+Out.Body.RotateVector(FVector(11.4,17.5,4.6)*S);
    FVector Hold=Out.Bottle+Out.Flask.RotateVector(FVector(5.8,-4.5,3.4)*S);
    Out.Support=FMath::Lerp(Normal,Hold,Reach)+FVector(6,-4,3)*FMath::Sin(PI*Reach);
    return Out;
}
}
void AShiftPilot::Dress()
{
    if(!Suit||!RestPose.Num())return;
    bool Demo=Page==EShiftPage::Station||Page==EShiftPage::Uniform||Page==EShiftPage::Records||((Page==EShiftPage::Notes||Page==EShiftPage::Settings)&&Back==EShiftPage::Station);
    const float Speed=Demo?0:FMath::SmoothStep(1.f,149.f,R.StrideRate);
    float Arrival=0;
    const auto Clip=InterpolateEntry(Index,Page==EShiftPage::Uniform&&(!Probe||RollFilm||Sample<764||Sample>=3411)?Since:12,Arrival);
    auto Move=[&](FName Name,FQuat Q){
        auto* T=RestPose.Find(Name);if(!T)return;
        Suit->SetBoneRotationByName(Name,(Q*T->GetRotation()).Rotator(),EBoneSpaces::ComponentSpace);
    };
    const float Wave=FMath::Sin(Clock*2.4f);
    float Run=FMath::SmoothStep(168.f,421.f,R.StrideRate);
    float Struck=FMath::Sin(PI*R.Hit/.45f);
    float Fall=FMath::SmoothStep(.06f,1.22f,R.Death);
    float Kick=FMath::Sin(PI*FMath::Square(R.Recoil/.21f));
    float Bash=FMath::Sin(PI*FMath::Clamp(R.Slash/.43f,0.f,1.f));
    float Dodge=FMath::Sin(PI*FMath::Clamp(R.Dash/.41f,0.f,1.f));
    const auto GripPose=Carry(*this);
    const bool FP=First&&!Demo&&R.Execute<=0;
    auto Pose=[&](int Side,int Axis){
        double T=32*FMath::Frac(Walk+.5f*Side);
        int I=FMath::Clamp(int(T),0,31);
        float P=FMath::Lerp(Steps[0][I][Axis],Steps[0][I+1][Axis],T-I);
        float Q=FMath::Lerp(Steps[1][I][Axis],Steps[1][I+1][Axis],T-I);
        return FMath::Lerp(P,Q,Run);
    };
    float Bob=(Pose(0,3)*.72-3.3)*Speed;
    for(int j:{0,1}){
        float Contact=.58f-.23f*Run;
        float Phase=FMath::Frac(Walk+j*.5f);
        if(Phase<Contact){
            float Span=Speed*FMath::Min(59.f,FMath::Abs(.5f*Contact-Phase)*R.StrideLength/.74f);
            Bob=FMath::Min(Bob,FMath::Sqrt(113.2f*113.2f-Span*Span)-113.f);
        }
    }
    FVector Offset(0,0,Bob-10*Dodge-5*Struck-17*R.FloorHit-48*Fall);
    if(Demo){
        Body->SetActorLocationAndRotation(FVector(0,243,0)+FVector(-Clip.Offset.Y,Clip.Offset.X,Clip.Offset.Z)*74,FRotator(0,94+Spin-Clip.Yaw,0));
        Offset=FVector::ZeroVector;
    }
    Suit->SetRelativeLocation(Offset);
    const float ShoulderTurn=Demo?Clip.Chest.Z*.76:Speed*Pose(0,4)*.54+12*R.HurtSide*Struck+(R.Duel?(R.Chain%2?39:-39)*Bash:0);
    const FRotator Upper(Demo?Clip.Chest.Y*.52:Struck*11*R.HurtSide,ShoulderTurn,Demo?Clip.Chest.X*.54:Speed*5+Struck*12+Fall*57+18*Dodge);
    Move(TEXT("Spine"),FQuat::Slerp(FQuat::Identity,Upper.Quaternion(),.38));
    Move(TEXT("Chest"),Upper.Quaternion());
    for(int s:{-1,1}){
        int J=(s+1)/2;
        FString Side=s>0?TEXT("R"):TEXT("L");
        auto Bone=[&](const TCHAR* Part){return FName(*(FString(Part)+Side));};
        auto Axis=[](double X,double Y,double Z){return FQuat::FindBetweenNormals(-FVector::UpVector,FVector(X,Y,Z).GetSafeNormal());};
        float T=FMath::Frac(Walk+J*.5f),Contact=.58f-.23f*Run;
        float Flight=FMath::SmoothStep(Contact-.035f,Contact+.095f,T)*(1-FMath::SmoothStep(.89f,1.f,T));
        float Plant=(.5f*Contact-T)*R.StrideLength/.74f;
        float Advance=FMath::Lerp(Plant,Pose(J,0),Flight);
        if(T>=.89f)Advance=FMath::Lerp(Pose(J,0),Contact*R.StrideLength/.74f*.5f,FMath::SmoothStep(.89f,1.f,T));
        FVector Foot=R.FootDir*FMath::Clamp(Advance,-60.f,60.f)*Speed;
        Foot.X=FMath::Clamp(Foot.X*s,-7.,45.)*s;
        Foot.Z=-113-Offset.Z+Flight*Speed*FMath::Max(0.f,113+Pose(J,1));
        if(R.P.Z>3&&!Demo)Foot=FVector(s*6,s*33,-81+11*s);
        if(Arrival>0){
            FVector Mark=Clip.Feet[J]*100;Mark.X*=s;
            Mark.Z-=FMath::Min(0.,100*Clip.Offset.Z);
            Foot=FMath::Lerp(Foot,Mark,Arrival);
        }
        FQuat Thigh,Knee;
        TwoLink(Foot,FVector(s*.14,1,0),56.2,57.1,Thigh,Knee);
        Move(Bone(TEXT("Hip")),Thigh);
        Move(Bone(TEXT("KneeFold")),FQuat::Slerp(Thigh,Knee,.5));
        Move(Bone(TEXT("Knee")),Knee);
        Move(Bone(TEXT("Ankle")),FQuat(FVector::ForwardVector,FMath::DegreesToRadians(Pose(J,2)*Flight*Speed*.73f)));
        FQuat Arm,Fore;
        const FVector Origin=Suit->GetBoneLocationByName(Bone(TEXT("Shoulder")),EBoneSpaces::ComponentSpace);
        if(Demo){
            FVector Neutral(s*32.8,4.5+1.5*Wave,120.6);
            FVector Target=Clip.Hands[J]*100;Target.X*=s;
            TwoLink(FMath::Lerp(Neutral,Target,Arrival)-Origin,FVector(s*.79,-.54,-.72),39,38.3,Arm,Fore);
        }else if(R.Duel){
            double Swing=(R.Chain%2==0?s==1:s==-1)?Bash:0;
            float Finish=FMath::Sin(FMath::Clamp(1-R.Execute/1.53f,0.f,1.f)*PI);
            Arm=Axis(.33*s,.34+.96*Swing+.35*R.Guarding,-.87+.89*Swing+.7*Finish);
            Fore=Axis(-.3*s,.82,-.32+1.21*R.Guarding+.69*Swing+.41*Finish);
        }else{
            FVector Target=s<0?GripPose.Main:GripPose.Support;
            if(Fall>0)Target=FMath::Lerp(Target,Origin+FVector(s*8,15,-74),Fall);
            FVector PalmOffset=s<0?FVector(-3,-8,-1):FMath::Lerp(FVector(3,-8,-1),FVector(1,-5,-4),GripPose.Reach);
            Target+=GripPose.Body.RotateVector(PalmOffset);
            TwoLink(Target-Origin,FVector(s*.51,-.22,-1),39,34,Arm,Fore);
        }
        Move(Bone(TEXT("Shoulder")),Arm);
        Move(Bone(TEXT("ElbowFold")),FQuat::Slerp(Arm,Fore,.5));
        Move(Bone(TEXT("Elbow")),Fore);
        Move(Bone(TEXT("Twist")),Fore);
        FQuat Wrist=FQuat::Slerp(Fore,FQuat::Identity,Demo?.24:.49);
        if(!Demo&&!R.Duel&&Fall==0){
            FQuat Palm=s<0?GripPose.Body:GripPose.Flask;
            float Flex=s>0?GripPose.Reach:0;
            auto Goal=Palm*FQuat(FVector::ForwardVector,1.49-.15*Flex)*FQuat(FVector::UpVector,-.14*s-s*.2*Flex);
            const double FlexLimit=FMath::DegreesToRadians(49.);
            Wrist=FQuat::Slerp(Fore,Goal,FMath::Min(.83,FlexLimit/FMath::Max(.01,Fore.AngularDistance(Goal))));
        }
        Move(Bone(TEXT("Wrist")),Wrist);
        for(int f=0;f<5;f++)for(int k=0;k<3;k++){
            FName Name(*FString::Printf(TEXT("Digit%s%d%d"),*Side,f,k));
            const double Weight=(!Demo&&s>0&&!R.Duel)?1.-.63*FMath::Sin(PI*GripPose.Reach):1.;
            const double Flex=(Demo?(f==4?.07:.092+.027*f+.014*Wave):(f==4?-.14:.72+.067*f))*(k+1)*Weight;
            Move(Name,Wrist*FQuat(FVector(0,s,0),Flex));
        }
    }
    FRotator Tilt=Demo?FRotator(Clip.Head.Y,Clip.Head.Z+3*Wave,Clip.Head.X+2-Wave):FRotator(Struck*7,0,-.54*Pitch+Struck*13+62*Fall);
    Head->SetRelativeRotation(Tilt);
    Head->SetRelativeLocation(Offset+Suit->GetBoneLocationByName(TEXT("Head"),EBoneSpaces::ComponentSpace)+FVector(0,.2,-3.05));
    Move(TEXT("Head"),Tilt.Quaternion());
}
void AShiftPilot::Paint()
{
    for(auto& Pair:Frames)Pair.Value.Reset();
    if(Page==EShiftPage::Uniform&&(!Probe||RollFilm||Sample>=3411)&&(Index==9||Index==13)){
        const bool Horse=Index==13;
        const float Depart=Horse?FMath::SmoothStep(1.50f,3.28f,Since):FMath::SmoothStep(1.08f,2.25f,Since);
        if(Depart<.999f){
            const float Ride=FMath::SmoothStep(0.f,1.45f,Since);
            const FRotator Pose(0,Spin+(Horse?157-10*Ride+42*Depart:158+46*Depart),0);
            FVector At=Body->GetActorLocation();
            At.Z=Horse?FMath::Max(0.,At.Z-41.44):0.;
            if(Since>(Horse?1.44f:1.f)){
                FVector Exit=Horse?FVector(.17+.92*Depart,-.26-5.83*Depart,0):FVector(.04+.63*Depart,-.11-5.48*Depart,0);
                At=FVector(0,243,0)+Exit*74;
            }
            if(Horse){
                Piece(TEXT("CreatureBay"),At,FVector(.74),Pose);
                float Strength=.36+.64*FMath::Max(1-Ride,Depart);
                for(int Foot=0;Foot<4;Foot++){
                    const bool Front=Foot>=2;
                    float Phase=Since*9.7+(Foot==0||Foot==3?0:PI)+(Front?.3:0);
                    FVector Hip=At+Pose.RotateVector(FVector(Foot%2?23:-23,Front?47:-53,117)*.74);
                    float Swing=Strength*FMath::Sin(Phase);
                    float Lift=FMath::Max(0.f,Strength*FMath::Cos(Phase));
                    Piece(Front?TEXT("BayLeg1"):TEXT("BayLeg0"),Hip,FVector(.74,.74,.74-.083*Lift),
                        (Pose.Quaternion()*FRotator(0,0,18*Swing).Quaternion()).Rotator());
                }
                FVector Grip=Suit->GetBoneLocationByName(TEXT("PalmL"),EBoneSpaces::WorldSpace);
                Grip=FMath::Lerp(Grip,At+Pose.RotateVector(FVector(0,17,134)),FMath::SmoothStep(1.44f,1.81f,Since));
                for(int SideSign:{-1,1}){
                    FVector Bit=At+Pose.RotateVector(FVector(11*SideSign,92,141));
                    FVector Mid=(Bit+Grip)*.5+FVector(0,0,-10);
                    Line(TEXT("RodCable"),Bit,Mid,.012);Line(TEXT("RodCable"),Mid,Grip,.012);
                }
                if(Since<1.64f){
                    const float Loop=1-FMath::SmoothStep(1.12f,1.64f,Since);
                    FVector Hand=Suit->GetBoneLocationByName(TEXT("PalmR"),EBoneSpaces::WorldSpace);
                    FVector Last=Hand;
                    for(int k=1;k<=40;k++){
                        float A=k*2*PI/40, T=Since*12;
                        FVector Next=Hand+FVector(35*(1-FMath::Cos(A)),30*FMath::Sin(A),10*FMath::Sin(2*A+T)-10*FMath::Sin(T)+15*(1-FMath::Cos(A)))*Loop;
                        Next=Hand+FRotator(0,Since*640,0).RotateVector(Next-Hand);
                        Line(TEXT("RodPaint"),Last,Next,.012*Loop);Last=Next;
                    }
                }
            }else Piece(TEXT("Scrambler"),At,FVector(.74),Pose);
        }
    }
    if(Page==EShiftPage::Run||Page==EShiftPage::Pause||Page==EShiftPage::Cards||Page==EShiftPage::Relic||Page==EShiftPage::Lost||Page==EShiftPage::Won||Page==EShiftPage::Cores||Page==EShiftPage::Album||Page==EShiftPage::Mutation){
        FVector D=FRotator(Pitch,Yaw,0).Vector(),Side=FRotator(0,Yaw+90,0).Vector();
        if(!R.Duel&&!(Probe&&!RollFilm&&Sample>=827&&Sample<=3002)){
            auto CarryPose=Carry(*this);
            FTransform Space=Suit->GetComponentTransform();
            FQuat Pose=Space.GetRotation()*CarryPose.Body;
            FVector Palm=Space.TransformPosition(CarryPose.Main);
            const double S=.74*CarryPose.Scale;
            Piece(TEXT("Hydrant"),Palm,FVector(S),Pose.Rotator());
            FQuat Tank=Space.GetRotation()*CarryPose.Flask;
            Piece(TEXT("WaterTank"),Space.TransformPosition(CarryPose.Bottle)-Tank.RotateVector(FVector(0,0,23.4*S)),FVector(S),Tank.Rotator());
            FVector Muzzle=Palm+Pose.RotateVector(FVector(0,40.5,11.7)*S);
            if(R.Recoil>.04){
                float f=1-R.Recoil/.21;
                for(int j=0;j<7;j++){
                    FVector End=Muzzle+D*(172*f+j*5)+Side*FMath::Cos(j*8.f)*f*8+FVector(0,0,f*FMath::Sin(j*7.f)*13);
                    Piece(Shift::Glow[R.Element<0?4:R.Element],End,FVector(.21,.034,.034),D.Rotation());
                }
                if(f<.46)Line(TEXT("RodTube"),Muzzle,Muzzle+D*82,.04);
            }
        }else if(R.Duel&&!(Probe&&!RollFilm&&Sample>=827&&Sample<=3002)){
            for(int s:{-1,1}){
                FVector Palm=Suit->GetBoneLocationByName(s>0?TEXT("PalmR"):TEXT("PalmL"),EBoneSpaces::WorldSpace);
                if(First)Palm=Eye+Forward*34+Side*s*21-FVector(0,0,32);
                float Swing=(R.Chain%2==0?s==1:s==-1)?FMath::Sin(PI*R.Slash/.43f):0;
                FVector V=FVector(0,0,.87-1.08*Swing)+D*(.26+Swing)+Side*s*(R.Guarding?-.71:.36);
                Piece(TEXT("Plunger"),Palm,FVector(1),FRotationMatrix::MakeFromZ(V).Rotator());
            }
        }
        for(auto& E:R.Enemies){
            FVector P=E.P;
            float Face=(R.P-P).Rotation().Yaw;
            if((E.Wind>0||E.Recovery>.18)&&!E.Aim.IsNearlyZero())Face=E.Aim.Rotation().Yaw;
            float Wind=E.Wind/FMath::Max(.02f,E.Lead);
            float Tilt=(E.Stun>0?23:0)+E.Flash*123;
            P+= (P-R.P).GetSafeNormal2D()*FMath::Sin(E.Flash*22)*11;
            Parade(E,P,Face,Tilt);
            if(E.Elite){
                auto Crown=P+FVector(0,0,174*E.Size);
                Piece(TEXT("DropBrass"),Crown,FVector(.7,.7,.19));
                for(int i=0;i<6;i++)Piece(TEXT("DropSun"),Crown+FRotator(0,i*60,0).Vector()*26,FVector(.12,.12,.49));
            }
            FVector Center=P+FVector(0,0,E.Size*75);
            if(E.Flash>0)Piece(TEXT("DropTube"),Center,FVector(.96,.99,1.2)*E.Size*E.Flash*14);
            if(E.Wind>0){
                FVector Tell=P+FVector(0,0,E.Size*190);
                Piece(E.Blue?TEXT("DropMoon"):TEXT("DropStop"),Tell,FVector(.24+Wind*.23));
                if(E.Boss){
                    Line(E.Blue?TEXT("RodMoon"):TEXT("RodStop"),Tell-FVector(0,105,0),Tell+FVector(0,105,0),.035);
                }
            }
            if(E.Burn>0||E.Slow>0)for(int k=0;k<7;k++){
                float a=k*.9f+Clock*2;
                Piece(E.Slow>0?TEXT("DropMoon"):E.Mark==2?TEXT("DropLava"):TEXT("DropBlue"),Center+FVector(72*FMath::Cos(a),72*FMath::Sin(a),38*FMath::Sin(a*3+Clock))*E.Size,FVector(.096,.096,.32)*E.Size);
            }
        }
        for(auto& E:R.Departing){
            float A=E.Fade;
            Parade(E,E.P+E.Aim*95*A+FVector(0,0,48*FMath::Sin(A*PI*1.22)),(-E.Aim).Rotation().Yaw,0);
        }
        RenderFields();
        if(R.Contract==1){
            Piece(TEXT("DropSteel"),R.Depot+FVector(0,0,52),FVector(.95,.95,1.45));
            for(int k=0;k<3;k++)Piece(TEXT("DropBrass"),R.Depot+FVector(0,0,22+41*k),FVector(1.15,1.15,.19));
            Line(TEXT("RodSun"),R.Depot,R.Depot+FVector(0,0,501),.075);
            for(int k=0;k<48;k++){
                auto V=FRotator(0,k*7.5,0).Vector();
                Piece(TEXT("DropSun"),R.Depot+V*496+FVector(0,0,10),FVector(.16,.16,.4));
            }
        }
        for(auto& B:R.Shots){
            Piece(B.Foe?TEXT("DropStop"):Shift::Glow[FMath::Clamp(R.Element<0?4:R.Element,0,4)],B.P,FVector(B.Size*2,B.Size,B.Size),B.V.Rotation());
        }
        for(auto& P:R.Gems)Piece(TEXT("DropTube"),P+FVector(0,0,6*FMath::Sin(Clock*3+P.X)),FVector(.095,.095,.145));
        for(auto& F:R.FX)Piece(F.Mesh,F.P,FVector(F.Size*F.Left/F.Life));
        if(R.Night&&!R.Duel)for(int i=0;i<120;i++){
            float a=i*UE_TWO_PI/120;
            Piece(TEXT("DropMoon"),R.Center+FVector(R.Radius*FMath::Cos(a),R.Radius*FMath::Sin(a),13+9*FMath::Sin(Clock*3+i)),FVector(.15,.15,.42));
        }
        if(R.Beam>0&&(!R.Upgraded||R.Has(TEXT("OX")))){
            FVector Source=R.P+D*68+Side*19+FVector(0,0,133);
            Line(R.Element==2?TEXT("RodSun"):R.Element==1?TEXT("RodMoon"):TEXT("RodTube"),Source,Source+D*4450,.32+.05*FMath::Sin(Clock*40));
        }
        if(R.Control>0)for(int i=0;i<88;i++){
            float a=i*2.41+Clock*4.7,r=98+(i%14)*33,z=22+(i%14)*38;
            Piece(TEXT("DropTube"),R.P+FVector(FMath::Cos(a)*r,FMath::Sin(a)*r,z),FVector(.13,.56,.11),FRotator(0,FMath::RadiansToDegrees(a),0));
        }
    }
    Flashlight->SetWorldLocation(R.P+FVector(0,0,168)+Forward*94);
    Flashlight->SetIntensity(R.Flash*1800+(R.Beam>0?340:0));
    for(auto& Pair:Moving){
        auto* M=Pair.Value;
        auto& Poses=Frames.FindOrAdd(Pair.Key);
        if(M->GetInstanceCount()!=Poses.Num()){
            M->ClearInstances();
            if(Poses.Num())M->AddInstances(Poses,false);
        }else if(Poses.Num())M->BatchUpdateInstancesTransforms(0,Poses,false,true,true);
    }
}
