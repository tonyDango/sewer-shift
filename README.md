# 又是类涂🤮

![《又是类涂》泵站宣传头图。戴眼镜的主角手持滋水枪，身后是污怪和戴王冠的首领。](docs/previews/pump-station-banner.webp)

七号泵站还有十二分钟才开闸，一群会喷污水、会抡刀的 💩 已经爬上栈道。一把滋水枪，两根马桶搋子，两种截然不同的下井方式。

**[下载 Windows 64 位试玩版 · v3.5](https://github.com/tonyDango/sewer-shift/releases/download/v3.5/SewerShift-v3.5-windows-x86_64.zip)**　·　[历代版本](RELEASES.md)

解压 ZIP，双击 `SewerShift.exe` 即可开玩。打开游戏就站在七号泵站的夜班控制台旁，在分流指示牌上直接选模式。

![v3.1 实机界面：右侧导航和设置面板](docs/previews/station-ui-v3.1.webp)

## 水枪生存

撑过十二分钟，等七号泵站开闸。每局都从基础水枪出发。每打中五枪，第五发水锤会炸开，推走挤在一起的追兵。升级时从三张随机改装卡里选一张。你可以把枪改成火、冰、毒、电或贯穿水枪，也可以一路保留基础水枪，把升级花在走位、换水、护具、拾取、瞄准和浮标上。整局有两次重抽。

- **想边跑边打**，用 Q 撞穿追兵，再按一次折返捡经验。装上回收鱼雷后，捡经验还能向身边的敌人发射追踪水弹。
- **想打准一点**，开镜等准星收紧，命中后用 E 轰击标记，可以更早再用 Q。水量剩一半以内时趁还有水按 R，下一次 E 会打得更重。
- **想玩元素**，毒胶可以封住路口，冰能留住追兵，雷会在怪群间跳跃。火枪也可以配冰系 Q，撞冻敌人再开火能打出冷热冲击。
- **X 充满后**，基础水枪可以朝不同方向连轰三次。改造后，X 可以变成定点火柱、沿准星扫射的高压水刀，或两架跟着你打的护航浮标。

右上角的小地图跟随人物朝向旋转。受伤后趁早捡经验或主动换水能抢回部分生命，血量低时，屏幕四周会持续泛红。

![试射台内的燃烧、冻结、中毒和连锁放电](docs/validation/v3.5/statuses.webp)

## 首领连战

七位首领共 44 套固定刀路，最长一套十二拍。红光来时，在命中前点右键弹刀，蓝光用 Shift 闪避。持刀首领也会接住你的技能并反弹追击。找收招空隙削减生命，能减慢对手的架势恢复；连续弹刀或进攻打崩架势后，靠近按左键发动双搋子处决。镜头随锁身、落击和首领倒地切换，一次处决整管生命。末段首领需要三次处决。

招式预警贴在首领身上，低血提示留在屏幕边缘。处决特写开始时界面自动淡出。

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
| Q / E | 冲撞、折返 / 瞄准轰击，可分别改造 | 破流钻击 / 翻潮剪 |
| R | 换水匣 | 释放满压大招 |
| X | 满能量连轰三次，可改造成一次发动的持续攻击 | — |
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
