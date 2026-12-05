# 又是类涂🤮

![《又是类涂》泵站宣传头图。戴眼镜的主角手持滋水枪，身后是污怪和戴王冠的首领。](docs/previews/pump-station-banner.webp)

七号泵站还有十二分钟才开闸，一群会喷污水、会抡刀的 💩 已经爬上栈道。一把滋水枪，两根马桶搋子，两种截然不同的下井方式。

**[下载 Windows 64 位试玩版 · v3.4](https://github.com/tonyDango/sewer-shift/releases/download/v3.4/SewerShift-v3.4-windows-x86_64.zip)**　·　[历代版本](RELEASES.md)

解压 ZIP，双击 `SewerShift.exe` 即可开玩。打开游戏就站在七号泵站的夜班控制台旁，在分流指示牌上直接选模式。

![v3.1 实机界面：右侧导航和设置面板](docs/previews/station-ui-v3.1.webp)

## 水枪生存

出勤前选一把喷头，可以先对替身试射。绿泥抛投在怪群前方留池，跨渠电极在第三次命中时跳电，热洗扇贴身叠热，冻铆针第三针结壳、第四针碎冰。贯流水枪适合沿一条直线打穿多只污怪。

一局十二分钟。每次升级三选一，可给本枪装分支部件，也可从换匣、机动、护具、拾取、瞄具和浮标中开启最多三条回路。整局有两次重抽。试试用拾取回路搭配毒枪，滑行时留下毒池，再沿原路回锚，一边捡经验一边打伤池里的怪。

Q 首按滑行、再按回锚。E 对准地面部署分流闸。压力满后，四秒内最多按三次 X，每次都能重新瞄准。右上角的小地图随人物朝向旋转，圆点是敌人，金色菱形是污王。

![五种喷头的出勤准备间](docs/validation/v3.3/prepare.webp)

## 首领连战

七位首领共 44 套固定刀路，最长一套十二拍。红光来时，在命中前点右键弹刀，蓝光用 Shift 闪避。持刀首领也会接住你的技能并反弹追击。找收招空隙削减生命，能减慢对手的架势恢复；连续弹刀或进攻打崩架势后，靠近按左键发动双搋子处决。镜头随锁身、落击和首领倒地切换，一次处决整管生命。末段首领需要三次处决。

亮红和亮蓝只留给招式预警；低血时画面边缘褪色发暗，不会和红光弹刀混淆。处决特写开始时界面自动淡出。

## 更衣室与泵站配乐

主菜单进入「更衣」，点布样看登场。雾灯侦探背身压低帽檐，插兜转向镜头。赤峡牛仔骑马甩着套索，翻身跃下马鞍。原装白衫和十三套主题服装各有自己的动作。

![雾灯侦探与赤峡牛仔的更衣室实机登场动画](docs/previews/wardrobe-entrances-v3.4.webp)

再点同一块布样可以重播。拖动人物或点「看背面」「近看」可随时查看衣服细节。「穿上」会将选择保存到水枪生存和首领连战。

主菜单、水枪生存与首领连战各有一首原创循环配乐。可以在「设置」单独调整配乐音量。主菜单的「操作速查」和「纪录」随时可查。

<details>
<summary><strong>操作速查</strong></summary>

WASD 移动，鼠标环视，空格跳跃，Shift 闪避，Esc 暂停。

| 按键 | 水枪生存 | 首领连战 |
| --- | --- | --- |
| 左键 | 单点射水，按住连发 | 四段普攻，空中按下砸地，靠近破势首领时处决 |
| 右键 | 按住开镜，蓄满后打出聚焦射击 | 点按弹刀，按住防御 |
| Q / E | 回水锚（可折返） / 分流闸 | 破流钻击 / 翻潮剪 |
| R | 换水匣 | 释放满压大招 |
| X | 分段泄洪（最多三次） | — |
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
