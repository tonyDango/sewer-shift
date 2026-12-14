# 素材来源与许可

项目原创代码及文档采用[项目 MIT 许可](LICENSE)。下面列出随源码或 Windows 发行包提供的第三方材料。历史版本使用其中与该版内容对应的材料。

## Unreal Engine

UE 版使用 Epic Games 的 Unreal Engine。项目 MIT 许可不涵盖引擎及引擎第三方组件，发行包另附引擎生成的 NOTICES.txt。经典版独立运行。

Unreal® Engine, Copyright 1998–2026, Epic Games, Inc. All rights reserved.
Unreal® is a trademark or registered trademark of Epic Games, Inc. in the United States of America and elsewhere.

## Godot

Windows 游戏程序嵌入 Godot Engine。引擎采用 MIT 许可。Copyright © 2014–present Godot Engine contributors；Copyright © 2007–2014 Juan Linietsky, Ariel Manzur。[引擎许可原文](licenses/godot-MIT.txt) · [Godot 4.5.1 的第三方版权与许可清单](licenses/godot-third-party.txt) · [Godot 官方许可说明](https://godotengine.org/license/)

## 字体和标题

| 使用位置 | 作者和修改 | 许可 |
| --- | --- | --- |
| Shift Sans SC（v6.0 起） | [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc)，Copyright 2014–2021 Adobe。由 `art/type/industrial.py` 实例化为固定字重，改为项目内名称，使用等宽计时数字。 | [SIL Open Font License 1.1](ui/type/OFL.txt) |
| 旧版 Sluice Ink、Sluice Signcut、Station Ledger Serif 和 ZCOOL XiaoWei | 旧字库和生成工具归档在 `art/type/`，不随 v5.10 游戏程序加载。Copyright © 2018 The ZCOOL XiaoWei Project Authors、2017–2023 Adobe 及项目贡献者。 | [SIL Open Font License 1.1](art/type/OFL.txt) |
| 标题中文字形（v1.4–v2.9） | Ma Shan Zheng，Copyright © 2018 The Ma Shan Zheng Project Authors。 | [SIL Open Font License 1.1](licenses/ma-shan-zheng-OFL.txt) |

标题右侧的呕吐脸、路线标志和界面边框由项目代码绘制。v5.0 的漫画封面 `ui/cover.png` 与改装贴纸图集 `ui/stickers.png` 由 OpenAI ImageGen 辅助制作，封面使用项目角色参考。界面正文、标题与数字随游戏内置。

## 泵站材质

`station/` 中的下列颜色与法线贴图来自 Poly Haven，以 CC0 1.0 提供。[Poly Haven 资产许可](https://polyhaven.com/license)

| 材质 | 作者 |
| --- | --- |
| [Factory Brick](https://polyhaven.com/a/factory_brick) | Rob Tuytel |
| [Concrete Floor Damaged 01](https://polyhaven.com/a/concrete_floor_damaged_01) | Rob Tuytel |
| [Concrete Floor Worn 001](https://polyhaven.com/a/concrete_floor_worn_001) | Dimitrios Savva、Rico Cilliers |
| [Rusty Metal 05](https://polyhaven.com/a/rusty_metal_05) | Amal Kumar |

## 人物模型

v5.2 至 v5.4 沿用项目原有的人物设定和 v5.1 网格，依据头部三视图和斜角参考重新拟合主角，在 Godot 中烘焙静态 UV 贴图。源码附有 Blender 工作文件和制作脚本，作为输入的原始人像与设定图不在公开包内。

v5.1 在 v5.0 多角度人像贴图和既有造型的基础上，用 Blender 重建面部曲面、眼睑、角膜、眉发、眼镜配件与常服细节。制作脚本和可编辑网格随源码提供，照片原件不随包分发。

v4.6 主角采用项目实拍参考衍生的三视图。制作时将校准后的参考图与 PSHuman 输出的六视角色彩及法线配准，在本地重建、修形和烘焙，独立制作镜架。高精度母模位于 `art/keeper-pshuman.glb`。PSHuman 由 Peng Li 等作者开发，使用了其公开的六视角模型权重。[项目与作者](https://github.com/pengHTYX/PSHuman) · [权重及 CC BY 4.0 许可](https://huggingface.co/pengHTYX/PSHuman_Unclip_768_6views) · [制作所用的 Space](https://huggingface.co/spaces/jonasgk/PSHuman-120)

较早版本的主角面部使用 MediaPipe 的 canonical face model 拓扑进行拟合，经过校准、细分、重塑和贴图，输出为 Godot 可导入的模型。原始拓扑采用 Apache License 2.0。MediaPipe 用于制作角色，运行游戏只需要包内已有的模型。[MediaPipe 原始模型](https://github.com/google-ai-edge/mediapipe/blob/v0.10.14/mediapipe/modules/face_geometry/data/canonical_face_model.obj) · [上游许可全文](licenses/mediapipe-Apache-2.0.txt)

人物外观依据项目的参考人像制作。项目代码的 MIT 许可只涉及著作权授权，使用真人形象仍涉及当事人的肖像权益。

## 游戏配乐、音效与界面插图

更衣室的十二种服装造型及菜单、生存、连战配乐均为本项目原创。

泵房底噪、脚步、金属弹刀和水枪命中声等音效在项目制作过程中合成。v2.2–v2.9 改装手册的器材插图 `ui/press_atlas.png` 使用图像生成工具为本项目制作，v3.0 起界面不再使用该插图。

## Unreal character fitting and locomotion

The MakeHuman HM08 fitting data and derived skin weights use the MakeHuman core
mesh, Asian male young morph and default rig weights. Source [MakeHuman data](https://github.com/makehumancommunity/makehuman/tree/master/makehuman/data).
Copyright (c) 2020, 2021 Data Collection AB, Joel Palmius and Jonas Hauquier.
Original work by Manuel Bastioni and the MakeHuman team. [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

The locomotion curves are derived from walks and runs 07_01 and 09_01.
The data used in this project was obtained from [mocap.cs.cmu.edu](https://mocap.cs.cmu.edu/).
The database was created with funding from NSF EIA-0196217.
No raw motion capture files are distributed with this game.
