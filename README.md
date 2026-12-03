# 又是类涂🤮

七号泵站的闸门还有十二分钟才能重开。拿起连发滋水枪，在污潮里守住泵站；也可以带上两根马桶搋子，挑战七位守闸首领。这是一款用 Godot 制作的单人 3D 动作游戏。

## 在 Windows 上玩

1. [直接下载 v2.5 Windows 版](https://github.com/tonyDango/sewer-shift/releases/download/v2.5/SewerShift-v2.5-windows-x86_64.zip)。也可以在 [GitHub Releases](https://github.com/tonyDango/sewer-shift/releases) 选择其他版本。
2. 如果从版本页进入，在 **Assets** 中下载文件名以 `windows-x86_64.zip` 结尾的游戏包。
3. 把 ZIP 解压到本地文件夹，双击 **`SewerShift.exe`**。游戏引擎和运行所需的游戏资源已经打进可执行文件。

从最初《零号堵塞》的双搋原型到七场首领连战，历次玩法变更、旧标题版本和各个安装包的来源见[发行档案](RELEASES.md)。

设置与纪录保存在 `%APPDATA%\Godot\app_userdata\零号堵塞\shift.cfg`。升级时可以把新版解压到另一个目录，沿用同一份纪录。

## 值勤员

v2.5 恢复了 v2.3 的正脸，并根据新三视图重做人物侧后方的轮廓。在主菜单打开「查看人物近照」，可切换头部和全身，直接查看正面、侧面、背面，也可以逐步转动。

![v2.5 值勤员头部的正面、侧面和背面游戏实拍](docs/previews/keeper-v2.5.jpg)

[v2.3 与 v2.5 同镜位正脸对照](docs/previews/face-comparison.jpg) · [全身三视图](docs/previews/uniform-v2.5.jpg)

## 两种值守方式

| 模式 | 怎么玩 |
| --- | --- |
| 水枪生存 | 第三人称射击。守住泵站十二分钟，迎击六段污潮。第一次升级选定主喷头，后续可接入辅助回路，改写射击、突进、控制技和满压大招。 |
| 首领连战 | 按顺序与七位首领单挑。看起手辨认连招，红光弹刀、蓝光闪避，再利用收势反击。可以在暂停菜单里的「首领招式簿」查看当前对手的拍序。 |

### 水枪怎么改装

第一次升级从三个主喷头里选一个。贯流适合把敌人引成纵队，焰炬适合在近处横扫，霜针适合先冻住前排再打碎冰壳。按住右键观察准星两侧的弧线，蓄满再开火可以打出聚焦射击。

![首次改装时从三个主喷头选一个的游戏画面](docs/previews/nozzle-selection-v2.5.jpg)

| 主喷头 | 一条可走的路线 |
| --- | --- |
| 贯流 | 装上虹吸回水阀，从纵队身上收回弹药。卷扬水索让 E 把散开的敌人拉成一组，双闸并流让大招从左右两侧同时射击。 |
| 焰炬 | 腰射用火扇扫近身，开镜把火束压窄、射得更远。飞火引线让燃烧中的敌人倒下时传火，负压燃烧室让 E 聚怪点火，熔炉泄洪让大招喷出持续火扇。 |
| 霜针 | 连射积寒，再命中冻结目标触发碎冰。搭配冲泵可以用突进撞碎冰壳，搭配潜望可以借瞄准折射追击相邻敌人。 |

辅助回路可以混装。冲泵围绕突进和扇射，凝网围绕标记和跳电，潜望围绕开镜和聚焦。每系有 9 件专属改装，另有 9 项需要指定组合的跨系联动。进化至少需要本系 5 件、全局 10 件，终式还需要前置进化、本系 7 件、全局 17 件。暂停时打开「本局改装图谱」可以查看每一项的效果、条件和装配状态。

受伤后屏幕边缘会提示来袭方向。生命低于 35% 时，从第二次升级开始，三选一中最多每隔三级会出现一次井下急救包，你可以用一次改装机会换取回血和护盾。经验滴的音调越高，距离下一次升级越近。

### 默认按键（v2.5）

| 动作 | 水枪生存 | 首领连战 |
| --- | --- | --- |
| 移动、环视 | WASD 或方向键、鼠标 | WASD 或方向键、鼠标 |
| 左键 | 单击射水，按住连发 | 连按打出四段轻击，空中点击下砸 |
| 右键 | 按住开镜，蓄满聚焦后射击 | 点按弹刀，按住防御 |
| 鼠标中键 | — | 锁定或解除锁定 |
| Shift + 左键 | — | 松开突刺，长按蓄力后松开 |
| F、空格 | 跳跃、闪避 | 跳跃、闪避 |
| Q、E | 突进、控制弹，技能可随改装改变 | 破流钻击、翻潮剪 |
| R | 更换水匣，打空自动换匣 | 满压释放逆流断潮 |
| X | 满压后释放当前改装的大招 | — |
| V | — | 切换第一人称和第三人称 |
| Esc | 暂停 | 暂停 |

## 从源码运行

1. 下载 **Godot 4.5.1-stable 标准版**。工程使用 GDScript 和 Compatibility 渲染器。[Godot 官方下载](https://godotengine.org/download/archive/4.5.1-stable/)
2. 在仓库页面选择 **Code → Download ZIP** 并解压，或运行 `git clone https://github.com/tonyDango/sewer-shift.git`。
3. 在 Godot 项目管理器里点击 **Import / 导入**，选择源码根目录的 `project.godot`。等待首次资源导入完成，按 **F5** 从主菜单启动游戏。

如果已经把 Godot 程序配置为命令 `godot`，也可以在源码根目录运行以下两行。

```powershell
godot --headless --editor --path . --import
godot --path .
```

## 导出 Windows 发行包

安装与编辑器版本完全匹配的 **4.5.1-stable 标准版导出模板**。编辑器中可使用 **Editor → Manage Export Templates** 安装，也可从上面的官方版本页下载。工程已配置名为 `Windows` 的 x86-64 发行预设。

```powershell
New-Item -ItemType Directory -Force Windows | Out-Null
godot --headless --editor --path . --import
godot --headless --path . --export-release Windows Windows/SewerShift.exe
```

导出后的程序位于 `Windows/SewerShift.exe`。重新分发时请随包保留项目和第三方许可文件。

## 许可

游戏代码采用 [MIT License](LICENSE)。字体、场景贴图、角色网格与引擎的来源和对应许可见[第三方说明](THIRD_PARTY_NOTICES.md)。
