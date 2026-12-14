#include "ShiftMode.h"
#include "Components/PoseableMeshComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"

void AShiftPilot::Dress()
{
    if(!Suit||!RestPose.Num())return;
    bool Demo=Page==EShiftPage::Station||Page==EShiftPage::Uniform||((Page==EShiftPage::Notes||Page==EShiftPage::Settings)&&Back==EShiftPage::Station);
    const float Speed=Demo?0:FMath::Min(1.f,R.Velocity.Size2D()/420.f);
    auto Move=[&](FName Name,FQuat Q){
        auto* T=RestPose.Find(Name);if(!T)return;
        Suit->SetBoneRotationByName(Name,(Q*T->GetRotation()).Rotator(),EBoneSpaces::ComponentSpace);
    };
    const double Wave=FMath::Sin(Clock*2.4);
    const double Gait=FMath::Sin(Walk)*Speed;
    const float Strike=FMath::Sin(PI*FMath::Clamp(R.Slash/.43f,0.f,1.f));
    const double Swap=FMath::Sin(R.Reload*PI);
    for(int s:{-1,1}){
        FString Side=s>0?TEXT("R"):TEXT("L");
        auto Bone=[&](const TCHAR* Part){return FName(*(FString(Part)+Side));};
        auto Axis=[](double X,double Y,double Z){return FQuat::FindBetweenNormals(-FVector::UpVector,FVector(X,Y,Z).GetSafeNormal());};
        double Leg=s*Gait;
        FQuat Thigh=Axis(.04*s,.66*Leg+.08*Speed+.33*(R.P.Z>2),-1);
        FQuat Knee=Axis(.03*s,.52*Leg-.88*Speed*FMath::Max(0.,s*FMath::Cos(Walk))-.46*(R.P.Z>2),-1);
        Move(Bone(TEXT("Hip")),Thigh);
        Move(Bone(TEXT("KneeFold")),FQuat::Slerp(Thigh,Knee,.5));
        Move(Bone(TEXT("Knee")),Knee);
        Move(Bone(TEXT("Ankle")),Axis(0,.1*Leg,-1));
        FQuat Arm,Fore;
        if(Demo){
            float Arrival=Page==EShiftPage::Uniform&&(!Probe||Sample<764)?FMath::Clamp(1-Since,0.f,1.f):0;
            float Tilt=FMath::Sin(PI*Arrival);
            Arm=Axis(s*(.175+.009*Wave),-.10+.23*Tilt,-1);
            Fore=Axis(-s*.048,.20+.03*Wave+.55*Tilt,-1+Tilt*(s==1?1.61:.52));
        }else if(R.Duel){
            double Swing=(R.Chain%2==0?s==1:s==-1)?Strike:0;
            Arm=Axis(.42*s,.34+.96*Swing+.35*R.Guarding,-.87+.89*Swing);
            Fore=Axis(-.3*s,.82,-.32+1.21*R.Guarding+.69*Swing);
        }else{
            // Two-link solve in mesh space. Both palms follow the same pump.
            const double P=FMath::DegreesToRadians(Pitch);
            FVector Target(-17.-s*1.3-s*26.9,35+((s+1)*10)*FMath::Cos(P),-27.+(s>0?34.:16.)*FMath::Sin(P)-13*Swap);
            FVector AxisToHand=Target.GetSafeNormal();
            FVector Pole(s*.57,-.28,-1.);
            FVector Out=(Pole-AxisToHand*Pole.Dot(AxisToHand)).GetSafeNormal();
            double d=FMath::Clamp(Target.Size(),4.,76.9);
            double a=(39.*39.-38.3*38.3+d*d)/(2*d);
            FVector Elbow=AxisToHand*a+Out*FMath::Sqrt(FMath::Max(.0,39.*39.-a*a));
            Arm=Axis(Elbow.X,Elbow.Y,Elbow.Z);
            FVector Hand=Target-Elbow;
            Fore=Axis(Hand.X,Hand.Y,Hand.Z);
        }
        Move(Bone(TEXT("Shoulder")),Arm);
        Move(Bone(TEXT("ElbowFold")),FQuat::Slerp(Arm,Fore,.5));
        Move(Bone(TEXT("Elbow")),Fore);
        Move(Bone(TEXT("Twist")),Fore);
        Move(Bone(TEXT("Wrist")),Fore);
        if(Demo){
            // A relaxed hand has progressively more curl towards the little finger.
            for(int f=0;f<5;f++)for(int k=0;k<3;k++){
                FName Name(*FString::Printf(TEXT("Digit%s%d%d"),*Side,f,k));
                const double Flex=(f==4?.07:.092+.027*f+.016*Wave)*(k+1);
                Move(Name,Fore*FQuat(FVector(0,s,0),Flex));
            }
        }else{
            for(int finger=0;finger<5;finger++)for(int k=0;k<3;k++){
                FName Name(*FString::Printf(TEXT("Digit%s%d%d"),*Side,finger,k));
                Move(Name,Fore*FQuat(FVector(0,s,0),(finger==0?.28:.43)*(k+1)));
            }
        }
    }
    if(Probe&&Sample==330){
        for(auto Key:{TEXT("ShoulderR"),TEXT("ElbowR"),TEXT("WristR"),TEXT("PalmR"),TEXT("PalmL")})
            UE_LOG(LogTemp,Display,TEXT("Pose %s: %s"),Key,*Suit->GetBoneLocationByName(Key,EBoneSpaces::ComponentSpace).ToString());
    }
    FRotator Tilt=Demo?FRotator(0,3*Wave,6.2-1.8*Wave):FRotator(0,0,-.54*Pitch);
    Head->SetRelativeRotation(Tilt);Move(TEXT("Head"),Tilt.Quaternion());
}
void AShiftPilot::Paint()
{
    for(auto& Pair:Frames)Pair.Value.Reset();
    if(Page==EShiftPage::Run||Page==EShiftPage::Pause||Page==EShiftPage::Cards||Page==EShiftPage::Relic||Page==EShiftPage::Lost||Page==EShiftPage::Won){
        FVector D=FRotator(Pitch,Yaw,0).Vector(),Side=FRotator(0,Yaw+90,0).Vector();
        if(!R.Duel&&!(Probe&&Sample>=827)){
            FVector Palm=Suit->GetBoneLocationByName(TEXT("PalmL"),EBoneSpaces::WorldSpace);
            if(First)Palm=Eye+Forward*40+Side*19-FVector(0,0,22);
            float Reload=FMath::Sin(PI*R.Reload);
            auto Alignment=FRotationMatrix::MakeFromYZ(D,FVector::UpVector).Rotator();
            Alignment.Roll+=Reload*36;
            Piece(TEXT("Hydrant"),Palm-D*FMath::Min(5.f,R.Fire*34),FVector(.83),Alignment);
            if(R.Fire>.08||R.Beam>0)Line(TEXT("RodTube"),Palm+D*33+FVector(0,0,10),R.P+D*95+Side*19+FVector(0,0,132),.027f);
        }else if(R.Duel&&!(Probe&&Sample>=827)){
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
            P.Z+=5.+FMath::Sin(6*Clock+E.Move)*3;
            float Face=(R.P-P).Rotation().Yaw;
            float Wind=E.Wind/FMath::Max(.02f,E.Lead);
            float Tilt=Wind*21-(E.Stun>0?32:0)-E.Flash*72;
            if(E.Kind<2)Tilt+=1.85f*FMath::Sin(R.Time*12+E.Serial);
            Piece(FString::Printf(TEXT("Creature%d"),E.Kind),P,FVector(E.Size,E.Size,E.Size*(1-Wind*.13)),FRotator(0,Face-90,-Tilt));
            if(E.Kind==2||E.Kind==3){
                const FRotator Facing(0,Face-90,-Tilt);
                const float Flap=E.Slow>0?1.2f:E.Boss?3.8f:6.f;
                const float Angle=FMath::Sin(R.Time*Flap+Clock*.46f+E.Serial)*20.f+Wind*23;
                for(int s:{-1,1}){
                    auto Q=Facing.Quaternion()*FQuat(FVector::YAxisVector,FMath::DegreesToRadians(Angle*s));
                    auto Shoulder=Facing.RotateVector(FVector(s*34,-23,95)*E.Size);
                    Piece(s<0?TEXT("MantleL"):TEXT("MantleR"),P+Shoulder,FVector(E.Size),Q.Rotator());
                }
            }
            FVector Center=P+FVector(0,0,E.Size*75);
            if(E.Flash>0)Piece(TEXT("DropTube"),Center,FVector(.96,.99,1.2)*E.Size*E.Flash*14);
            if(E.Wind>0){
                FVector Tell=P+FVector(0,0,E.Size*138);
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
        for(auto& B:R.Shots){
            Piece(B.Foe?TEXT("DropStop"):Shift::Glow[FMath::Clamp(R.Element<0?4:R.Element,0,4)],B.P,FVector(B.Size*2,B.Size,B.Size),B.V.Rotation());
        }
        for(auto& P:R.Gems)Piece(TEXT("DropTube"),P+FVector(0,0,6*FMath::Sin(Clock*3+P.X)),FVector(.095,.095,.145));
        for(auto& F:R.FX)Piece(F.Mesh,F.P,FVector(F.Size*F.Left/F.Life));
        if(R.Night&&!R.Duel)for(int i=0;i<120;i++){
            float a=i*UE_TWO_PI/120;
            Piece(TEXT("DropMoon"),R.Center+FVector(R.Radius*FMath::Cos(a),R.Radius*FMath::Sin(a),13+9*FMath::Sin(Clock*3+i)),FVector(.15,.15,.42));
        }
        if(R.Beam>0){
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
