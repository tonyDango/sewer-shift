# 又是类涂🤮

![《又是类涂》泵站宣传头图。戴眼镜的主角手持滋水枪，身后是污怪和戴王冠的首领。](docs/previews/pump-station-banner.webp)

七号泵站还有十二分钟才开闸，一群会喷污水、会抡刀的 💩 已经爬上栈道。一把滋水枪，两根马桶搋子，两种截然不同的下井方式。

**[下载 Windows 64 位版 · v2.7](https://github.com/tonyDango/sewer-shift/releases/download/v2.7/SewerShift-v2.7-windows-x86_64.zip)**　·　[历代版本](RELEASES.md)

解压 ZIP，双击 `SewerShift.exe` 即可开玩。

## 水枪生存

第三人称射击肉鸽。污潮分六个阶段，后段还会涌出戴王冠的污王。首次升级选定主喷头，用**贯流**打穿一列污怪，用**焰炬**横扫近身的敌群，或用**霜针**把前排冻住再击碎。辅助改装还能让突进撞碎冰壳，让开镜射击在敌群间折射。

## 首领连战

换上双搋子，依次挑战七位守闸首领。看清起手，**红光点右键弹刀，蓝光按空格闪避**。同一套连招的光色和节拍固定。留住体力，等对手收招，再接四段轻击或一记蓄力突刺。

<details>
<summary><strong>操作速查</strong></summary>

WASD 移动，鼠标环视，F 跳跃，空格闪避，Esc 暂停。

| 按键 | 水枪生存 | 首领连战 |
| --- | --- | --- |
| 左键 | 单点射水，按住连发 | 连按轻击，空中按下砸地 |
| 右键 | 按住开镜，蓄满后打出聚焦射击 | 点按弹刀，按住防御 |
| Q / E | 突进 / 控制技，随改装进化 | 破流钻击 / 翻潮剪 |
| R | 换水匣 | 释放满压大招 |
| X | 释放满压大招 | — |
| 中键 | — | 锁定或解除锁定 |
| Shift + 左键 | — | 突刺，长按蓄力后松开 |
| V | — | 切换第一或第三人称 |

</details>

<details>
<summary><strong>从源码运行与导出</strong></summary>

下载 Godot 4.5.1-stable 标准版，导入仓库根目录的 `project.godot`，等待资源导入完成后按 F5 运行。[Godot 官方下载](https://godotengine.org/download/archive/4.5.1-stable/)

已配置 `godot` 命令时，也可以从终端启动。

```powershell
git clone https://github.com/tonyDango/sewer-shift.git
cd sewer-shift
godot --editor --path . --import
godot --path .
```

要导出 Windows 程序，先在 Godot 的「管理导出模板」里安装同版本模板，再运行以下命令。

```powershell
New-Item -ItemType Directory -Force Windows | Out-Null
godot --headless --path . --export-release Windows Windows/SewerShift.exe
```

角色模型可用 Blender 4.3 打开。下载完整源码后打开 `art/keeper.blend`，它会载入同目录的头部、发型和服装工程。游戏使用已导出的 GLB。[Blender 源文件](art/)

Windows 设置和纪录位于 `%APPDATA%\Godot\app_userdata\又是类涂\shift.cfg`。从 v2.5 或更早版本升级时，首次启动会自动接续已有纪录。

</details>

代码采用 MIT 许可。[项目许可](LICENSE) · [素材来源与许可](THIRD_PARTY_NOTICES.md)
