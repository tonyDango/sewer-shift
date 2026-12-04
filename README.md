# 又是类涂🤮

![《又是类涂》泵站宣传头图。戴眼镜的主角手持滋水枪，身后是污怪和戴王冠的首领。](docs/previews/pump-station-banner.webp)

七号泵站还有十二分钟才开闸，一群会喷污水、会抡刀的 💩 已经爬上栈道。一把滋水枪，两根马桶搋子，两种截然不同的下井方式。

**[下载 Windows 64 位版 · v3.2](https://github.com/tonyDango/sewer-shift/releases/download/v3.2/SewerShift-v3.2-windows-x86_64.zip)**　·　[历代版本](RELEASES.md)

解压 ZIP，双击 `SewerShift.exe` 即可开玩。打开游戏就站在七号泵站的夜班控制台旁，在分流指示牌上直接选模式。

![v3.1 实机界面：右侧导航和设置面板](docs/previews/station-ui-v3.1.webp)

## 水枪生存

第三人称射击肉鸽。污潮分六个阶段，后段还会涌出戴王冠的污王。首次升级选定主喷头，用**贯流**打穿一列污怪，用**焰炬**横扫近身的敌群，或用**霜针**把前排冻住再击碎。辅助改装还能让突进撞碎冰壳，让开镜射击在敌群间折射。

剩余水量、换匣进度和开镜蓄力都画在准星旁的弧上，蓄满时弧会合拢。六系改装各有颜色和标志，升级卡片写明这次改变什么、能和手上的哪件改装联动。

淤泥团开局有 48 点生命，基础水枪需要五发直击。水枪生存的敌人会随时间变得更耐打，三次出场的冠冕污王各需单独应对。

## 首领连战

七位首领共 44 套固定刀路，最长一套十二拍。红光来时，在命中前点右键弹刀，蓝光用 Shift 闪避。持刀首领也会接住你的技能并反弹追击。找收招空隙削减生命，能减慢对手的架势恢复；连续弹刀或进攻打崩架势后，靠近按左键发动双搋子处决。镜头随锁身、落击和首领倒地切换，一次处决整管生命。末段首领需要三次处决。

亮红和亮蓝只留给招式预警；低血时画面边缘褪色发暗，不会和红光弹刀混淆。处决特写开始时界面自动淡出。

## 更衣室与泵站配乐

主菜单进入「更衣」，点布样即可试穿，拖动人物或点「看背面」「近看」查看刺绣、背瓶和衣摆。点「穿上」保存，水枪生存和首领连战都会穿上所选服装。原装白衫与十三套服装均可直接使用。十套旧装配有专属帽饰或头巾；赤峡牛仔穿鞍革马甲和马靴，卷檐毡帽上镶着一圈银扣。

![更衣室实机：十套服装的头饰、赤峡牛仔与原装白衫的正背面对照](docs/previews/headwear-v3.2.webp)

主菜单、水枪生存与首领连战各有一首原创循环配乐。可以在「设置」单独调整配乐音量。主菜单的「操作速查」和「纪录」随时可查。

<details>
<summary><strong>操作速查</strong></summary>

WASD 移动，鼠标环视，空格跳跃，Shift 闪避，Esc 暂停。

| 按键 | 水枪生存 | 首领连战 |
| --- | --- | --- |
| 左键 | 单点射水，按住连发 | 四段普攻，空中按下砸地，靠近破势首领时处决 |
| 右键 | 按住开镜，蓄满后打出聚焦射击 | 点按弹刀，按住防御 |
| Q / E | 突进 / 控制技，随改装进化 | 破流钻击 / 翻潮剪 |
| R | 换水匣 | 释放满压大招 |
| X | 释放满压大招 | — |
| 中键 | — | 锁定或解除锁定 |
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
