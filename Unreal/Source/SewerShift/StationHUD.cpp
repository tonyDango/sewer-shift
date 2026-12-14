#include "ShiftMode.h"
#include "Engine/Canvas.h"
#include "Engine/Font.h"
#include "Engine/Texture2D.h"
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
    if(A->Probe&&!A->RollFilm&&((A->Sample>=764&&A->Sample<=3002)||(A->Sample>3065&&A->Sample<3138)))return;
    auto& R=A->R;
    const P Page=A->Page;
    using C=FLinearColor;
    const C Paper(1,.876,.592),Dim(.52,.71,.58),Ice(.088,.87,.77),Warm(1,.578,.093),Red(1,.099,.024),Ink(.0024,.008,.013),Dark(.005,.042,.052,.974),Teal(.011,.17,.168),Rust(.62,.091,.022);
    const C Tints[]={C(.51,.96,.18),C(1,.86,.19),C(1,.21,.06),C(.32,.63,1),Ice,C(.94,.58,.11),C(1,.72,.3),C(.98,.34,.37),C(.25,1,.51),C(.85,.95,.12),C(.67,.44,1),C(.65,.39,1),Warm,Ice};
    const float S=FMath::Min(Canvas->SizeX/1280.f,Canvas->SizeY/720.f),W=Canvas->SizeX/S,H=Canvas->SizeY/S;
    const float X=W*.5f,Y=H*.5f;
    float MouseX=-1,MouseY=-1;
    if(!A->Probe&&A->GetMousePosition(MouseX,MouseY)){MouseX/=S;MouseY/=S;}
    int Previous=A->Hover;
    if(!A->Probe&&MouseX>=0&&FVector2D(MouseX,MouseY)!=A->LastMouse){A->LastMouse=FVector2D(MouseX,MouseY);A->MouseMode=true;}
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
        bool Inside=MouseX>=x&&MouseX<x+w&&MouseY>=y&&MouseY<y+h;
        if(Inside){A->Hover=N;if(N!=Previous&&A->MouseMode)A->Play(TEXT("click"),.115,1.43);}
        return A->MouseMode?Inside:A->Selected==N;
    };
    auto Tag=[&](float x,float y,float w,float h,C col,float cut=8.f){
        Rect(x,y+cut,w,h-2*cut,col);
        for(int j=0;j<4;j++){
            float dx=cut*(1-j*.25f),dy=cut*.25;
            Rect(x+dx,y+dy*j,w-2*dx,dy+.3,col);
            Rect(x+dx,y+h-dy*(j+1),w-2*dx,dy+.3,col);
        }
    };
    auto Badge=[&](float x,float y,float w,float h,C col,C edge,float cut=8.f){
        Tag(x+4,y+6,w,h,Ink,cut);Tag(x,y,w,h,Ink,cut);Tag(x+2,y+2,w-4,h-4,edge,cut-2);
        Tag(x+4,y+4,w-8,h-8,col,cut-3);
    };
    auto Art=[&](const TCHAR* Name,float x,float y,float w,float h,int Icon=-1,float Angle=0.f){
        auto* Tex=Cast<UTexture2D>(A->Asset(Name,UTexture2D::StaticClass()));
        if(!Tex)return;
        float U=0,V=0,I=1,J=1;
        if(Icon>=0){
            U=(Icon%4)*.25f;V=(Icon/4)/3.f;I=.25;J=1.f/3;
            if(Icon>=8){const float Cuts[]={0,222,441,658,890};U=Cuts[Icon-8]/890;I=Cuts[Icon-7]/890-U;}
        }
        DrawTexture(Tex,x*S,y*S,w*S,h*S,U,V,I,J,C::White,BLEND_Translucent,1,false,Angle,FVector2D(.5,.5));
    };
    auto Seal=[&](int Id,float x,float y,float size){if(Id>=0&&Id<12)Art(TEXT("StationSeals"),x,y,size,size,Id);};
    auto Arrow=[&](float x,float y,C col){
        Seg(x-5,y-8,x+4,y,col,4);Seg(x+4,y,x-5,y+8,col,4);
    };
    auto Button=[&](int N,FString Label,float x,float y,float w=286.f){
        bool On=Hit(N,x,y,w,47);
        if(On){x+=4;y-=2;}
        Badge(x,y,w,44,On?Warm:Teal,On?Paper:C(.051,.30,.266));
        Print(Label,x+17,y+6,20,On?Ink:Paper);
        Arrow(x+w-24,y+22,On?Ink:Dim);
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
    if(Page==P::Station||Page==P::Dispatch){
        float Wide=FMath::Max(W,1280.f*H/720.f);
        Art(TEXT("StationCover"),X-Wide*.5,Y-Wide*.28125,Wide,Wide*.5625);
        float x=W*.041f,y=Y-281;
        for(int i=0;i<51;i++){
            float v=FMath::Fmod(801+i*99-A->Clock*(14+(i%6)*4)+72000.f,H);
            float u=FMath::Fmod(i*273.5f,W)+FMath::Sin(A->Clock+i)*5;
            Seg(u,v,u+3,v-4-i%5,C(1,.81,.33,.41),1+i%2);
        }
        Seg(0,y+101,x+481,y+63,Ink,178);
        Seg(0,y+101,x+481,y+63,Warm,170);
        Seg(0,y+101,x+481,y+63,Dark,161);
        Art(TEXT("StationLogo"),x-18,y+11,493,139,-1,-4);
        for(int i=0;i<4;i++)Seg(0,y+194+i*4,x+420-56*i,y+163+i*4,Warm,2);
        Print(TEXT("VOL. 06    /    七号泵站"),x+1,y+195,18,Warm);
        if(Page==P::Dispatch){
            Badge(x-14,Y-29,444,265,Dark,Teal,13);
            Button(0,TEXT("单人出发"),x+11,Y-2,392);
            Button(1,TEXT("局域网联机     /     经典版   2–4 人"),x+11,Y+58,392);
            Button(2,TEXT("返回"),x+11,Y+118,392);
            Print(R.Notice>0?R.Message:TEXT("联机将切换至经典版房间大厅"),x+20,Y+182,16,Dim);
            return;
        }
        for(int i=0;i<2;i++){
            float v=Y-18+i*97;
            bool On=Hit(i,x-6,v,435,82);
            float u=x+(On?11:0);
            Badge(u,v,408,77,On?Warm:Teal,Paper,13);
            C col=On?Ink:Paper;
            Tag(u+10,v+10,55,57,On?Rust:Dark,7);
            Print(i?TEXT("02"):TEXT("01"),u+37,v+16,27,Paper,.5);
            Print(i?TEXT("首领连战"):TEXT("水枪生存"),u+83,v+12,32,col);
            Print(i?TEXT("七场"):TEXT("1–4 人"),u+286,v+24,17,col);
            for(int j=0;j<2;j++)Arrow(u+355+j*15,v+39,col);
            if(On){Stripe(u+66,v+73,16);Seg(u+84,v+60,u+210,v+56,Rust,3);}
        }
        const TCHAR* Rail[]={TEXT("更衣"),TEXT("设置"),TEXT("纪录"),TEXT("操作速查"),TEXT("退出")};
        for(int i=0;i<5;i++){
            float v=H-302+i*54;
            bool On=Hit(i+2,W-184,v,184,51);
            float u=W-171-(On?12:0);
            Badge(u,v,213,47,On?Warm:Paper,On?Paper:Teal);
            Tag(u+9,v+8,33,31,On?Rust:Dark,6);
            if(On)Arrow(u+26,v+24,Paper);else Print(FString::FromInt(i+1),u+25,v+11,15,Paper,.5);
            Print(Rail[i],u+56,v+7,20,Ink);
        }
        return;
    }
    if(Page==P::Uniform){
        Shade(610);
        Badge(41,47,341,79,Teal,Paper,14);
        Print(TEXT("更衣室"),64,55,36,Paper);
        Print(FString::Printf(TEXT("%02d   /   16"),A->Index+1),356,76,18,Warm,1);
        Stripe(232,117,14);
        for(int i=0;i<16;i++){
            float x=45+(i%2)*172,y=152+(i/2)*53;
            bool Hot=Hit(i,x,y,166,48);
            bool Pick=i==A->Index;
            Badge(x+(Hot?3:0),y,161,44,Pick?Warm:Hot?Paper:Dark,Pick?Paper:Hot?Warm:Teal);
            Print(Styles[i],x+12,y+9,17,Pick||Hot?Ink:Paper);
            if(i==A->Skin){Seg(x+132,y+23,x+138,y+29,Rust,4);Seg(x+138,y+29,x+150,y+15,Rust,4);}
        }
        Button(16,TEXT("穿上"),45,605,161);Button(17,TEXT("返回"),217,605,161);
        Tag(W-348,H-53,310,35,Dark);
        Print(TEXT("A / D  转动     Z / 滚轮  近看"),W-60,H-49,16,Paper,1);
        return;
    }
    if(Page==P::Records||Page==P::Mutation){
        Rect(0,0,W,H,C(.001,.005,.01,.61));
        Badge(X-306,Y-205,612,410,Dark,Paper,18);
        if(Page==P::Records){
            Print(TEXT("泵站纪录"),X,Y-172,33,Warm,.5);
            const TCHAR* Labels[]={TEXT("完成行动"),TEXT("单局最高击倒"),TEXT("连战最高进度")};
            int Values[]={A->Games,A->BestScore,A->BestRound};
            for(int j=0;j<3;j++){
                Tag(X-245,Y-86+j*56,490,47,Teal);
                Print(Labels[j],X-225,Y-77+j*56,20,Paper);
                Print(FString::FromInt(Values[j]),X+215,Y-77+j*56,20,Warm,1);
            }
        }else{
            Seal(R.Element,X-67,Y-238,134);
            for(auto& M:A->Album(R.Element))if(M.Id==R.Changed){
                Print(TEXT("X  异变    /    ")+M.Title,X,Y-75,30,Tints[R.Element],.5);
                for(int i=0;i<M.Effect.Len();i+=23)Print(M.Effect.Mid(i,23),X,Y+1+33*(i/23),19,Paper,.5);
            }
        }
        Button(0,Page==P::Records?TEXT("返回"):TEXT("继续"),X-125,Y+120,250);
        return;
    }
    if(Page==P::Album){
        Rect(0,0,W,H,C(.001,.004,.01,.67));
        Badge(X-536,Y-315,1072,630,Dark,Paper,16);
        Print(TEXT("改装图谱"),X-496,Y-290,32,Warm);
        for(int i=0;i<12;i++){
            float x=X-493+83*i,y=Y-225;
            bool On=Hit(i,x,y,79,77);
            if(i==A->AlbumRoute||On)Badge(x,y,75,74,On?Warm:Teal,Tints[i]);
            Seal(i,x+6,y+5,64);
            if(R.Mod[i])Print(FString::FromInt(R.Mod[i]),x+66,y+48,18,Paper,.5);
        }
        auto Nodes=A->Album(A->AlbumRoute);
        Print(FString::Printf(TEXT("%s   /   %d"),Routes[A->AlbumRoute],Nodes.Num()),X+485,Y-282,21,Tints[A->AlbumRoute],1);
        for(int i=0;i<5;i++){
            int j=A->AlbumOffset*5+i;
            if(!Nodes.IsValidIndex(j))break;
            const FMod& M=Nodes[j];float y=Y-136+i*72;
            bool Have=R.Has(*M.Id)||(R.Upgraded&&M.Id==R.Changed);
            Tag(X-490,y,980,65,Have?Teal:C(.008,.079,.088));
            Print(M.Title,X-469,y+13,19,Have?Warm:Paper);
            for(int k=0;k<M.Tier;k++)Rect(X-465+13*k,y+48,9,4,Tints[A->AlbumRoute]);
            for(int k=0;k<M.Effect.Len();k+=49)Print(M.Effect.Mid(k,49),X-235,y+7+21*(k/49),14,Paper);
        }
        Button(12,TEXT("上一页"),X-490,Y+241,146);Button(13,TEXT("下一页"),X-331,Y+241,146);
        Print(FString::Printf(TEXT("%02d   /   %02d"),A->AlbumOffset+1,(Nodes.Num()+4)/5),X,Y+249,18,Dim,.5);
        Button(14,TEXT("返回"),X+312,Y+241,176);
        return;
    }
    if((Page==P::Settings||Page==P::Notes||Page==P::Pause||Page==P::Lost||Page==P::Won)&&!(A->Probe&&A->Sample>=3139&&A->Sample<3275)){
        Rect(0,0,W,H,C(.001,.004,.005,.58));
        float x=X-292,y=Y-270;
        Badge(x,y,584,540,Dark,Paper,18);
        Tag(x+21,y+19,542,68,Teal,9);Stripe(x+42,y+49,5);
        Tag(x+464,y+34,77,36,Warm);
        Print(TEXT("07"),x+502,y+36,20,Ink,.5);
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
            const TCHAR* Labels[]={TEXT("继续"),TEXT("操作手册"),TEXT("设置"),TEXT("重新出发"),TEXT("回主菜单"),TEXT("改装图谱")};
            for(int i=0;i<6;i++)Button(i,Labels[i],x+42,y+116+65*i,500);
            if(R.Cores.Num()){
                Badge(x+605,y,258,540,Dark,Paper);
                Print(TEXT("泵芯   /   共鸣"),x+633,y+31,21,Warm);
                for(int i=0;i<R.Cores.Num();i++){
                    auto Disk=A->Core(R.Cores[i]);float v=y+89+72*i;
                    Seal(Disk.Route,x+621,v,41);Seal(FCString::Atoi(*Disk.Id),x+665,v,41);
                    Print(Disk.Title,x+715,v,17,Paper);
                    Print(A->Socket(R.Cores[i])>1?TEXT("共鸣"):TEXT("待激活"),x+715,v+25,14,Ice);
                }
            }
        }else{
            Print(R.Duel?Bosses[R.Round]:Maps[R.Map],X,y+148,33,Warm,.5);
            Print(FString::Printf(TEXT("击倒   %d       /       用时   %02d:%02d"),R.Kills,int(R.Total)/60,int(R.Total)%60),X,y+247,22,Paper,.5);
            Button(0,TEXT("再战"),x+42,y+358,500);Button(1,TEXT("回主菜单"),x+42,y+424,500);
        }
        return;
    }
    if(Page==P::Cards||Page==P::Relic||Page==P::Cores){
        Rect(0,0,W,H,C(.001,.005,.006,.69));
        Badge(X-193,Y-305,386,78,Teal,Paper,13);
        Print(Page==P::Cards?TEXT("选择改装"):Page==P::Cores?TEXT("选择泵芯"):TEXT("选择绝技"),X,Y-296,35,Paper,.5);
        for(int i=0;i<R.Cards.Num();i++){
            auto& M=R.Cards[i];
            float x=X-534+362*i,y=Y-153;
            C Col=Tints[M.Route];
            bool Focus=Hit(i,x,y-39,340,361),Pick=A->Chosen==i;
            if(Focus)y-=9;
            Badge(x,y,340,317,Pick?Teal:Dark,Pick?Paper:Col,17);
            Tag(x+8,y+8,324,66,Focus?Paper:Col);
            if(M.Route<12)Seal(M.Route,x+9,y-44,115);
            else {Stripe(x+23,y+25,7);Stripe(x+23,y+41,7);}
            Print(M.Route==12?TEXT("绝技"):M.Route==13?TEXT("补给"):Routes[M.Route],x+135,y+18,23,Ink);
            if(Page==P::Cores)Seal(FCString::Atoi(*M.Id),x+261,y+82,58);
            Print(M.Title,x+21,y+92,25,Paper);
            for(int k=0;k<M.Effect.Len();k+=17)Print(M.Effect.Mid(k,17),x+21,y+146+k/17*25,16,Paper);
            for(int k=0;k<M.Tier;k++)Seg(x+25+k*16,y+282,x+33+k*16,y+267,Col,6);
            if(Pick){Seg(x+281,y+276,x+292,y+286,Col,5);Seg(x+292,y+286,x+313,y+263,Col,5);}
            else Print(FString::FromInt(i+1),x+300,y+262,17,Col,.5);
        }
        Button(3,TEXT("确认"),X+345,Y+210,184);
        return;
    }
    if(R.HP<R.Max*.35f||R.Hit>0||R.Outside>0){
        float Alpha=FMath::Clamp((.35f-R.HP/R.Max)*2.15f+(R.HP<R.Max*.35f?.22f+.085f*FMath::Sin(A->Clock*5):0.f)+R.Hit*1.7f+R.Outside,0.f,.91f);
        for(int i=0;i<70;i++){
            C c(.61,.003,.001,Alpha*FMath::Square(1-i/70.f));
            Rect(0,2*i,W,2,c);Rect(0,H-2*i-2,W,2,c);Rect(i*2,0,2,H,c);Rect(W-i*2-2,0,2,H,c);
        }
    }
    if(R.Hit>0){
        float V=R.Hit/.45;
        Rect(0,0,W,H,C(.93,.012,.001,.13*V*V));
        for(int j=0;j<13;j++){
            float u=X+R.HurtSide*(X-28-j*4),v=H*FMath::Frac(.323f*j);
            Seg(u,v,u-R.HurtSide*(36+V*98),v+(Y-v)*.31,C(1,.023,.002,.68*V),4+9*V);
        }
    }
    if(R.Death>0){Rect(0,0,W,H,C(.008,.002,.005,FMath::Min(.91f,R.Death*.55f)));return;}
    if(R.Execute>0){Rect(0,0,W,59,Ink);Rect(0,H-59,W,59,Ink);return;}
    auto Bar=[&](float x,float y,float w,float h,float V,C Col){Rect(x,y,w,h,Dark);Rect(x,y,w*FMath::Clamp(V,0.f,1.f),h,Col);};
    auto World=[&](FVector V){
        FVector2D Out(-1000,-1000);
        if(!A->ProjectWorldLocationToScreen(V,Out))return FVector2D(-1000,-1000);
        return Out/S;
    };
    Badge(24,20,R.Duel?213:169,88,Dark,Teal,11);Print(Maps[R.Map],41,30,17,Paper);
    Stripe(121,36,5);
    Print(R.Duel?FString::Printf(TEXT("连战   %02d / 07"),R.Round+1):R.Night?TEXT("夜幕降临"):FString::Printf(TEXT("%02d:%02d"),int(240-R.Time)/60,int(240-R.Time)%60),41,57,28,Warm);
    if(!R.Duel){
        Arc(X,Y,4,1,Paper,1.4);
        for(int j:{-1,1}){Seg(X+j*10,Y,X+j*17,Y,Paper,1.5);Seg(X,Y+j*10,X,Y+j*17,Paper,1.5);}
        if(R.Impact>0)for(int i:{-1,1})for(int j:{-1,1})Seg(X+i*6,Y+j*6,X+i*(13+R.Impact*42),Y+j*(13+R.Impact*42),Warm,3);
        if(R.Reload>0){
            Arc(X,Y,39,1,Ink,5);Arc(X,Y,39,.095f,Warm,7,-1.570796f+R.Sweet*6.283185f);Arc(X,Y,39,1-R.Reload,Paper,2);
        }else if(R.Zoom>0)Arc(X,Y,31,R.Zoom,Ice,2);
        Tag(W-247,H-161,209,50,Dark);
        for(int j=0;j<5;j++)Seg(W-229+j*8,H-122,W-222+j*8,H-146,j<R.Ammo*5.f/R.Cap?Ice:Teal,4);
        Print(R.Beam>0?TEXT("X"):FString::FromInt(R.Ammo),W-131,H-165,33,Paper,1);
        Print(FString::Printf(TEXT("/   %d"),R.Cap),W-121,H-148,18,Dim);
        Badge(26,H-124,296,93,Dark,Teal);
        Print(FString::Printf(TEXT("Lv. %02d"),R.Level),41,H-65,15,Paper);
        Bar(106,H-53,199,4,R.XP/R.Need,Ice);
        float m=W-105,n=104;
        for(int i=-31;i<32;i++){float V=FMath::Sqrt(63.f*63.f-4*i*i);Rect(m-V,n+2*i-1,V*2,2.2,Dark);}
        Arc(m,n,65,1,Ink,6);Arc(m,n,64,1,Dim,2);Arc(m,n,32,1,Teal,1);
        for(int j=0;j<12;j++){float a=j*.5236f;Seg(m+FMath::Cos(a)*54,n+FMath::Sin(a)*54,m+FMath::Cos(a)*60,n+FMath::Sin(a)*60,Dim,1.6);}
        Seg(m-5,n-69,m,n-76,Warm,3);Seg(m,n-76,m+5,n-69,Warm,3);
        Seg(m-4,n+4,m,n-5,Ice,3);Seg(m+4,n+4,m,n-5,Ice,3);
        for(auto& E:R.Enemies){
            FVector D=(E.P-R.P).RotateAngleAxis(-A->Yaw,FVector::UpVector);
            if(D.Size2D()>2700)continue;
            float V=E.Boss?6:3;Rect(m+D.Y/44-V,n-D.X/44-V,V*2,V*2,E.Boss?Red:Warm);
        }
        if(R.Contract){
            auto V=(R.Depot-R.P).RotateAngleAxis(-A->Yaw,FVector::UpVector).GetClampedToMaxSize2D(2360);
            float bx=m+V.Y/44,by=n-V.X/44;
            Arc(bx,by,8,1,Ink,5);Arc(bx,by,8,1,Warm,3);
            Arc(m,n,71,R.Held,Warm,4);
            Print(FString::Printf(TEXT("%s   %ds"),R.Contract==1?TEXT("守泵"):TEXT("金冠"),FMath::CeilToInt((R.Contract==1?103:218)-R.Time)),m,n+72,16,Warm,.5);
        }
        if(R.Element>=0){
            int N=R.Mod[R.Element];
            for(int i=0;i<5;i++)Arc(64,H-153,22,.173f,N>=5?Ice:i<N?Tints[R.Element]:Ink,3,i*1.25664f-1.57f);
            Seal(R.Element,45,H-172,38);
            if(N>=5)Arc(64,H-153,22,1,C(.24,1,.29),3);
        }
    }else {Badge(26,H-124,296,93,Dark,Teal);Bar(41,H-59,264,5,R.Stance/100,Warm);}
    Print(FString::Printf(TEXT("%03d"),FMath::CeilToInt(R.HP)),72,H-123,23,Paper);
    Rect(43,H-109,20,7,Red);Rect(49,H-115,7,19,Red);
    if(R.Shield>0)Print(FString::Printf(TEXT("+%d"),int(R.Shield)),131,H-117,16,Ice);
    Stripe(245,H-109,7);
    Bar(41,H-86,264,10,R.HP/R.Max,R.HP<R.Max*.35f?Red:Warm);
    const TCHAR* Keys[]={TEXT("Q"),TEXT("E"),TEXT("X"),TEXT("C")};
    for(int i=0;i<(R.Super>=0?4:3);i++){
        float m=W-67-69*((R.Super>=0?3:2)-i),n=H-70;
        float Ready=i==2?R.Charge/100:1-R.CD[i]/R.MaxCD[i];
        bool Charged=Ready>=.999f;
        C Color=i>=2?Warm:Ice;
        Arc(m,n,14,1,Ink,29);Arc(m,n,13,Ready,Charged?Teal:C(.017,.09,.104),24);Arc(m,n,26,Ready,Color,3);
        if(i==2&&R.Ready>0)Arc(m,n,28+10*FMath::Frac(3*R.Ready),1,Warm,2);
        if(i==0&&!R.Duel)for(int s:{-1,1})Arc(m+s*7,n-33,3,1,Charged||(R.Turn>0&&s<0)?Color:Ink,5);
        if(i==0){Arrow(m-5,n-3,Paper);Arrow(m+4,n-3,Paper);}
        if(i==1){Arc(m,n-3,9,1,Paper,2);Arc(m,n-3,3,1,Paper,4);}
        if(i==2)for(int s:{-1,1}){Seg(m+s*13,n-5,m,n-16,Color,3);Seg(m+s*13,n-5,m,n+7,Color,3);}
        if(i==3)for(int k=0;k<3;k++)Seg(m-10+k*3,n-10+k*6,m+10-k*3,n-10+k*6,Paper,3);
        Tag(m-12,n+12,24,21,Charged?Paper:Teal,4);
        Print(Keys[i],m,n+11,14,Charged?Ink:Paper,.5);
    }
    for(auto& E:R.Enemies){
        if(!E.Boss)continue;
        Print(Bosses[R.Duel?R.Round:R.Map==0?0:R.Map==1?3:6],X,25,20,Paper,.5);
        Bar(X-234,65,468,8,E.HP/E.Max,C(.86,.36,.12));
        if(R.Duel){
            Bar(X-169,80,338,5,E.Stance/100,Warm);
            for(int i=0;i<E.Bars;i++)Rect(X-234+i*13,47,7,9,Warm);
        }
        auto M=World(E.P+FVector(0,0,E.Size*159));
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
