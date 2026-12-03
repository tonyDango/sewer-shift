# 又是类涂🤮

七号泵站的闸门还有十二分钟才能重开。拿起连发滋水枪，在污潮里守住泵站；也可以带上两根马桶搋子，挑战七位守闸首领。这是一款用 Godot 制作的单人 3D 动作游戏。

## 在 Windows 上玩

1. 打开 [GitHub Releases](https://github.com/tonyDango/sewer-shift/releases)，选择要玩的版本。要体验七场首领连战，可以[直接下载 v2.4 Windows 版](https://github.com/tonyDango/sewer-shift/releases/download/v2.4/SewerShift-v2.4-windows-x86_64.zip)。
2. 在该版本的 **Assets** 中下载 Windows x86-64 游戏包，例如 `SewerShift-v2.4-windows-x86_64.zip`。
3. 把 ZIP 解压到本地文件夹，双击 **`SewerShift.exe`**。游戏引擎和运行所需的游戏资源已经打进可执行文件。

从最初《零号堵塞》的双搋原型到七场首领连战，历次玩法变更、旧标题版本和各个安装包的来源见[发行档案](RELEASES.md)。

v2.4 的设置与纪录保存在 `%APPDATA%\Godot\app_userdata\零号堵塞\shift.cfg`。升级时可以把新版解压到另一个目录，沿用同一份纪录。

## 两种值守方式

| 模式 | 怎么玩 |
| --- | --- |
| 水枪生存 | 第三人称射击。守住泵站十二分钟，收集经验、选择改装。贯流可以打穿纵队并回水，冲泵让突进后的射击变成扇形，凝网能把命中伤害传给相邻敌人。三系可以混装。 |
| 首领连战 | 按顺序与七位首领单挑。看起手辨认连招，红光弹刀、蓝光闪避，再利用收势反击。可以在暂停菜单里的「首领招式簿」查看当前对手的拍序。 |

### 默认按键（v2.4）

| 动作 | 水枪生存 | 首领连战 |
| --- | --- | --- |
| 移动、环视 | WASD 或方向键、鼠标 | WASD 或方向键、鼠标 |
| 左键 | 单击射水，按住连发 | 连按打出四段轻击，空中点击下砸 |
| 右键 | 按住开镜 | 点按弹刀，按住防御 |
| 鼠标中键 | — | 锁定或解除锁定 |
| Shift + 左键 | — | 松开突刺，长按蓄力后松开 |
| F、空格 | 跳跃、闪避 | 跳跃、闪避 |
| Q、E | 水压突进、凝流弹 | 破流钻击、翻潮剪 |
| R | 更换水匣，打空自动换匣 | 满压释放逆流断潮 |
| X | 满压释放超压光束 | — |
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
