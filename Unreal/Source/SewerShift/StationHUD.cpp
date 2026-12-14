#include "ShiftMode.h"
#include "Engine/Canvas.h"
#include "Engine/Font.h"
#include "CanvasItem.h"
#include "Misc/Paths.h"
#include "Fonts/SlateFontInfo.h"
#include "Framework/Application/SlateApplication.h"
#include "Fonts/FontMeasure.h"
#include "GameFramework/GameUserSettings.h"

void AShiftHUD::DrawHUD()
{
    Super::DrawHUD();
    using namespace Shift;
    using P=EShiftPage;
    auto* A=Cast<AShiftPilot>(PlayerOwner);
    if(!A||!Canvas||!A->Lens)return;
    if(A->Probe&&A->Sample>=764)return;
    auto& R=A->R;
    const P Page=A->Page;
    using C=FLinearColor;
    const C Paper(.89,.905,.84),Dim(.47,.56,.54),Ice(.22,.85,.83),Warm(1,.57,.12),Red(1,.106,.046),Ink(.004,.012,.014),Dark(.004,.011,.015,.91);
    const C Tints[]={C(.51,.96,.18),C(1,.86,.19),C(1,.21,.06),C(.32,.63,1),Ice};
    const float S=FMath::Min(Canvas->SizeX/1280.f,Canvas->SizeY/720.f),W=Canvas->SizeX/S,H=Canvas->SizeY/S;
    const float X=W*.5f,Y=H*.5f;
    float MouseX=-1,MouseY=-1;
    if(!A->Probe&&A->GetMousePosition(MouseX,MouseY)){MouseX/=S;MouseY/=S;}
    A->Hover=-1;
    auto Rect=[&](float x,float y,float w,float h,C c){DrawRect(c,x*S,y*S,w*S,h*S);};
    auto Seg=[&](float x,float y,float a,float b,C c,float thick=1.f){DrawLine(x*S,y*S,a*S,b*S,c,thick*S);};
    auto Print=[&](const FString& Label,float x,float y,float Size,C Color,float Align=0.f){
        static FString Face=FPaths::ProjectContentDir()/TEXT("Fonts/ShiftSansSC.ttf");
        int px=FMath::Max(7,FMath::RoundToInt(Size*S*.75f));
        FString Key=FString::Printf(TEXT("Font%d"),px);
        UFont* Typeface=Cast<UFont>(A->Library.FindRef(Key));
        if(!Typeface){
            Typeface=NewObject<UFont>(this);
            Typeface->FontCacheType=EFontCacheType::Runtime;
            Typeface->LegacyFontSize=px;
            Typeface->GetMutableInternalCompositeFont().DefaultTypeface.Fonts.Emplace(FName(TEXT("Regular")),Face,EFontHinting::Default,EFontLoadingPolicy::LazyLoad);
            A->Library.Add(Key,Typeface);
        }
        FSlateFontInfo F=Typeface->GetLegacySlateFontInfo();
        if(Align>0)x-=FSlateApplication::Get().GetRenderer()->GetFontMeasureService()->Measure(Label,F).X/S*Align;
        FCanvasTextItem T(FVector2D(FMath::RoundToInt(x*S),FMath::RoundToInt(y*S)),FText::FromString(Label),Typeface,Color);
        T.EnableShadow(C(0,0,0,.38),FVector2D(0,1));
        Canvas->DrawItem(T);
    };
    auto Hit=[&](int N,float x,float y,float w,float h){
        if(MouseX>=x&&MouseX<x+w&&MouseY>=y&&MouseY<y+h){A->Hover=N;}
        return (A->Hover==N)||(A->Hover==-1&&A->Selected==N);
    };
    auto Button=[&](int N,FString Label,float x,float y,float w=286.f){
        bool On=Hit(N,x,y,w,46);
        Rect(x,y,w,43,On?Warm:C(.008,.018,.02,.72));
        if(!On)Rect(x,y+42,w,1,C(.48,.65,.64,.27));
        Print(Label,x+16,y+6,20,On?Ink:Paper);
        if(On){Seg(x+w-27,y+16,x+w-20,y+22,Ink,2);Seg(x+w-20,y+22,x+w-27,y+28,Ink,2);}
    };
    auto Arc=[&](float x,float y,float Rad,float Frac,C col,float stroke=2.f,float rotation=-1.570796f){
        int n=FMath::CeilToInt(FMath::Clamp(Frac,0.f,1.f)*64);
        for(int i=0;i<n;i++){
            float a=rotation+i*.09817477f,b=a+.09817477f;
            Seg(x+Rad*FMath::Cos(a),y+Rad*FMath::Sin(a),x+Rad*FMath::Cos(b),y+Rad*FMath::Sin(b),col,stroke);
        }
    };
    auto Shade=[&](float length){
        for(int i=0;i<128;i++)Rect(length*i/128,0,length/128+.18,H,C(.002,.008,.01,.96f*(1-FMath::SmoothStep(.18f,1.f,i/128.f))));
    };
    auto Stripe=[&](float x,float y,int Count){
        for(int i=0;i<Count;i++)Seg(x+8*i,y+8,x+8*i+4,y,Warm,3);
    };
    if(Page==P::Station){
        Shade(W*.62f);
        float x=78,y=Y-274;
        Stripe(x,y+6,6);
        Print(TEXT("排水管理处     /     夜间作业"),x+64,y-1,14,Dim);
        Print(TEXT("又是类涂"),x-5,y+28,80,Paper);
        Print(TEXT("S E W E R    S H I F T"),x+2,y+142,16,Warm);
        Rect(x,y+194,322,1,C(.44,.55,.53,.42));
        const TCHAR* Choices[]={TEXT("水枪生存"),TEXT("首领连战"),TEXT("更衣室"),TEXT("设置"),TEXT("操作手册"),TEXT("退出")};
        for(int i=0;i<6;i++){
            float v=y+206+52*i;
            if(MouseX>=x-12&&MouseX<x+306&&MouseY>=v&&MouseY<v+52)A->Hover=i;
        }
        int Focus=A->Hover<0?A->Selected:A->Hover;
        for(int i=0;i<6;i++){
            float v=y+206+52*i;
            bool On=i==Focus;
            if(On){Rect(x-11,v+3,4,43,Warm);Rect(x-4,v+3,309,43,C(.87,.56,.21,.13));}
            Print(FString::Printf(TEXT("0%d"),i+1),x+9,v+15,13,On?Warm:Dim);
            Print(Choices[i],x+(On?62:51),v+6,23,On?Warm:Paper);
            if(On)Seg(x+252,v+26,x+283,v+26,Warm,2);
        }
        Rect(x,H-74,322,1,C(.32,.48,.5,.41));
        Print(TEXT("07    /    七号泵站"),x,H-58,14,Dim);
        Print(TEXT("UE 5.9    /    6.0"),x+322,H-58,13,Dim,1);
        return;
    }
    if(Page==P::Uniform){
        Shade(530);
        Print(TEXT("更衣室"),64,55,40,Paper);
        Print(TEXT("出勤服装    /    16"),66,125,15,Warm);
        for(int i=0;i<16;i++){
            float x=64+(i%2)*161,y=174+(i/2)*51;
            bool Hot=Hit(i,x,y,156,48);
            Rect(x,y,153,44,i==A->Index?Warm:Hot?C(.06,.15,.14,.85):Dark);
            Print(Styles[i],x+15,y+8,17,i==A->Index?Ink:Paper);
            if(i==A->Skin)Rect(x+139,y+17,6,10,Ice);
        }
        Button(16,TEXT("穿上"),64,H-110,151);Button(17,TEXT("返回"),225,H-110,151);
        Print(TEXT("A / D  转动      Z / 滚轮  近看"),W-76,H-68,16,Paper,1);
        return;
    }
    if(Page==P::Settings||Page==P::Notes||Page==P::Pause||Page==P::Lost||Page==P::Won){
        Rect(0,0,W,H,C(.001,.004,.005,.58));
        float x=X-292,y=Y-270;
        Rect(x,y,584,540,Dark);Stripe(x+42,y+49,5);
        Print(Page==P::Settings?TEXT("设置"):Page==P::Pause?TEXT("暂停"):Page==P::Notes?TEXT("操作手册"):Page==P::Won?TEXT("排水完成"):TEXT("行动中止"),x+101,y+31,27,Paper);
        Rect(x+42,y+97,500,1,Dim);
        if(Page==P::Settings){
            FString Values[]={FString::Printf(TEXT("音量      %d%%"),FMath::RoundToInt(A->Volume*100)),FString::Printf(TEXT("视角灵敏度      %d%%"),FMath::RoundToInt(A->Sensitivity*100)),TEXT("画面质量      ")+FString(A->Quality==3?TEXT("极高"):A->Quality==2?TEXT("高"):A->Quality==1?TEXT("中"):TEXT("低")),TEXT("切换全屏 / 窗口"),TEXT("分辨率      ")+GEngine->GetGameUserSettings()->GetScreenResolution().ToString(),TEXT("返回")};
            for(int i=0;i<6;i++)Button(i,Values[i],x+42,y+135+i*60,500);
        }else if(Page==P::Notes){
            const TCHAR* Keys[]={TEXT("W A S D"),TEXT("空格   /   Shift"),TEXT("鼠标左键"),TEXT("鼠标右键"),TEXT("R"),TEXT("Q   /   E"),TEXT("X   /   C"),TEXT("V   /   中键")};
            const TCHAR* Acts[]={TEXT("移动"),TEXT("跳跃   /   闪避"),TEXT("喷水、连击、处决"),TEXT("蓄力瞄准、弹反或长按防御"),TEXT("换水，指针到达金色区域时再按"),TEXT("突进   /   震荡"),TEXT("大招   /   绝技"),TEXT("切换视角   /   连战锁定")};
            for(int i=0;i<8;i++){Print(Keys[i],x+42,y+116+i*39,17,Warm);Print(Acts[i],x+205,y+116+i*39,17,Paper);}
            Button(0,TEXT("返回"),x+42,y+462,500);
        }else if(Page==P::Pause){
            const TCHAR* Labels[]={TEXT("继续"),TEXT("操作手册"),TEXT("设置"),TEXT("重新出发"),TEXT("回主菜单")};
            for(int i=0;i<5;i++)Button(i,Labels[i],x+42,y+134+65*i,500);
        }else{
            Print(R.Duel?Bosses[R.Round]:Maps[R.Map],X,y+148,33,Warm,.5);
            Print(FString::Printf(TEXT("击倒   %d       /       用时   %02d:%02d"),R.Kills,int(R.Total)/60,int(R.Total)%60),X,y+247,22,Paper,.5);
            Button(0,TEXT("再战"),x+42,y+358,500);Button(1,TEXT("回主菜单"),x+42,y+424,500);
        }
        return;
    }
    if(Page==P::Cards||Page==P::Relic){
        Rect(0,0,W,H,C(.001,.005,.006,.69));
        Stripe(X-510,Y-233,6);
        Print(Page==P::Cards?TEXT("选择改装"):TEXT("绝技"),X-510,Y-207,36,Paper);
        for(int i=0;i<R.Cards.Num();i++){
            auto& M=R.Cards[i];
            float x=X-510+346*i,y=Y-110;
            C Col=M.Route<5?Tints[M.Route]:Warm;
            bool Focus=Hit(i,x,y,328,259);
            Rect(x,y,328,259,A->Chosen==i?C(.036,.097,.094):Dark);
            Rect(x,y,328,Focus||A->Chosen==i?5:1,Col);
            Print(M.Route>=12?TEXT("绝技"):Routes[M.Route],x+24,y+24,17,Col);
            Print(FString::FromInt(i+1),x+295,y+20,18,Dim,1);
            Print(M.Title,x+23,y+65,27,Paper);
            for(int k=0;k<M.Effect.Len();k+=15)Print(M.Effect.Mid(k,15),x+23,y+123+k/15*29,17,Paper);
            for(int k=0;k<M.Tier;k++)Rect(x+24+k*15,y+224,10,4,Col);
            if(A->Chosen==i)Print(TEXT("已选"),x+300,y+210,16,Col,1);
        }
        Button(3,TEXT("确认"),X+326,Y+186,184);
        return;
    }
    if(R.HP<35||R.Hit>0||R.Outside>0){
        float Alpha=FMath::Clamp((35-R.HP)/70+R.Hit*1.7f+R.Outside,0.f,.91f);
        for(int i=0;i<70;i++){
            C c(.61,.003,.001,Alpha*FMath::Square(1-i/70.f));
            Rect(0,2*i,W,2,c);Rect(0,H-2*i-2,W,2,c);Rect(i*2,0,2,H,c);Rect(W-i*2-2,0,2,H,c);
        }
    }
    if(R.Execute>0){Rect(0,0,W,59,Ink);Rect(0,H-59,W,59,Ink);return;}
    auto Bar=[&](float x,float y,float w,float h,float V,C Col){Rect(x,y,w,h,Dark);Rect(x,y,w*FMath::Clamp(V,0.f,1.f),h,Col);};
    auto World=[&](FVector V){
        FVector2D Out(-1000,-1000);
        if(!A->ProjectWorldLocationToScreen(V,Out))return FVector2D(-1000,-1000);
        return Out/S;
    };
    Rect(28,23,130,83,C(.002,.01,.01,.54));Print(Maps[R.Map],41,32,18,Paper);
    Print(R.Duel?FString::Printf(TEXT("连战   %02d / 07"),R.Round+1):R.Night?TEXT("夜幕降临"):FString::Printf(TEXT("%02d:%02d"),int(240-R.Time)/60,int(240-R.Time)%60),41,57,28,Warm);
    if(!R.Duel){
        Arc(X,Y,4,1,Paper,1.4);
        for(int j:{-1,1}){Seg(X+j*10,Y,X+j*17,Y,Paper,1.5);Seg(X,Y+j*10,X,Y+j*17,Paper,1.5);}
        if(R.Flash>0)for(int i:{-1,1})for(int j:{-1,1})Seg(X+i*6,Y+j*6,X+i*12,Y+j*12,Warm,2);
        if(R.Reload>0){
            Arc(X,Y,39,1,Ink,5);Arc(X,Y,39,.095f,Warm,7,-1.570796f+R.Sweet*6.283185f);Arc(X,Y,39,1-R.Reload,Paper,2);
        }else if(R.Zoom>0)Arc(X,Y,31,R.Zoom,Ice,2);
        Print(R.Beam>0?TEXT("X"):FString::FromInt(R.Ammo),W-145,H-153,36,Paper,1);
        Print(FString::Printf(TEXT("/   %d"),R.Cap),W-132,H-137,18,Dim);
        Print(FString::Printf(TEXT("Lv. %02d"),R.Level),41,H-65,15,Paper);
        Bar(106,H-53,199,4,R.XP/R.Need,Ice);
        float m=W-105,n=104;for(int r=1;r<63;r+=2)Arc(m,n,r,1,Dark,2.5);Arc(m,n,63,1,Dim,1);
        Seg(m-4,n+4,m,n-5,Ice,3);Seg(m+4,n+4,m,n-5,Ice,3);
        for(auto& E:R.Enemies){
            FVector D=(E.P-R.P).RotateAngleAxis(-A->Yaw,FVector::UpVector);
            if(D.Size2D()>2700)continue;
            float V=E.Boss?6:3;Rect(m+D.Y/44-V,n-D.X/44-V,V*2,V*2,E.Boss?Red:Warm);
        }
        if(R.Element>=0){
            int N=R.Mod[R.Element];
            for(int i=0;i<5;i++)Arc(64,H-153,22,.173f,N>=5?Ice:i<N?Tints[R.Element]:Ink,3,i*1.25664f-1.57f);
            Print(FString::FromInt(FMath::Min(N,5)),64,H-168,19,Paper,.5);
            Print(Routes[R.Element],98,H-168,18,Paper);
        }
    }else Bar(41,H-59,264,5,R.Stance/100,Warm);
    Print(FString::Printf(TEXT("%03d"),FMath::CeilToInt(R.HP)),41,H-129,27,Paper);
    if(R.Shield>0)Print(FString::Printf(TEXT("+%d"),int(R.Shield)),112,H-121,18,Ice);
    Bar(41,H-86,264,10,R.HP/R.Max,R.HP<35?Red:Paper);
    const TCHAR* Keys[]={TEXT("Q"),TEXT("E"),TEXT("X"),TEXT("C")};
    for(int i=0;i<(R.Super>=0?4:3);i++){
        float m=W-67-69*((R.Super>=0?3:2)-i),n=H-70;
        float Ready=i==2?R.Charge/100:1-R.CD[i]/R.MaxCD[i];
        Arc(m,n,13,1,Dark,25);Arc(m,n,26,1,Ink,3);Arc(m,n,26,Ready,i>=2?Warm:Ice,3);
        Print(Keys[i],m,n-15,20,Ready>=.999?Paper:Dim,.5);
    }
    for(auto& E:R.Enemies){
        if(!E.Boss)continue;
        Print(R.Duel?Bosses[R.Round]:R.Map==0?TEXT("七号闸主 · 裂钳"):R.Map==1?TEXT("钟楼翼龙 · 鸦冠"):TEXT("地狱之主 · 烬牙"),X,25,20,Paper,.5);
        Bar(X-234,65,468,8,E.HP/E.Max,C(.86,.36,.12));
        if(R.Duel){
            Bar(X-169,80,338,5,E.Stance/100,Warm);
            for(int i=0;i<E.Bars;i++)Rect(X-234+i*13,47,7,9,Warm);
        }
        auto M=World(E.P+FVector(0,0,E.Size*122));
        if(E.Wind>0&&R.Duel){
            C c=E.Blue?C(.02,.42,1):Red;
            Arc(M.X,M.Y,24+E.Wind*39,1,c,3);
            Print(E.Blue?TEXT("闪"):TEXT("挡"),M.X,M.Y-18,24,c,.5);
        }else if(E.Stun>0&&R.Duel)Print(TEXT("处决"),M.X,M.Y-18,26,Red,.5);
        else if(R.Lock)Arc(M.X,M.Y,9,1,Paper,2);
    }
    for(auto& N:R.Notes){auto v=World(N.P);Print(N.Label,v.X,v.Y,18,N.Tint,.5);}
    if(R.Notice>0){
        bool Night=R.Message==TEXT("夜幕降临");
        Print(R.Message,Night?X:41,Night?Y-150:H-219,Night?45:21,Warm,Night?.5:0);
    }
    if(R.Transition>0)Rect(0,0,W,H,C(0,0,0,FMath::Clamp(2.f-FMath::Abs(R.Transition-1.5f)*1.3f,0.f,1.f)));
}
