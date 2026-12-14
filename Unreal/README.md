# 又是类涂 · Unreal Engine 5.9

这是独立的 Windows C++ 工程。游戏在运行时从 Entry 建立场景和灯光，无需在关卡里手工摆放资产。所用数据源在同一仓库，生成的 FBX、纹理通道、uasset、缓存及引擎二进制不入库。

## 从干净的仓库构建

1. 安装 Godot 4.5.1、Epic 的 Unreal Engine 5.9、Visual Studio 2022 C++ Build Tools（MSVC 14.44、Windows 11 SDK、.NET Framework 开发工具包）、Blender 4.3 和 Python 3.12。项目路径宜使用英文短路径，例如 `D:\Games\SewerShift`。
2. 在仓库根目录运行以下 PowerShell 命令。已有的 Python 环境可以复用。脚本会将旧的生成资产移到本地 Bake 目录存档，重建时要留出空间。

```powershell
py -m pip install numpy opencv-python pillow soundfile fonttools
.\Unreal\Tools\Build.ps1 -Engine 'F:\Epic\UE_5.9\Engine' -Inspect -Package
```

3. 可选的 `-Inspect` 以离屏模式走访界面和战斗，在 `Unreal/Bake` 生成截图、导入清单和 `gameplay.txt`。它会改变这次测试中的地图、敌人和经验，不会控制桌面鼠标。可选的 `-Package` 生成 `Unreal/Builds/Windows/SewerShift.exe` 及配套文件。程序必须与 Engine、SewerShift 子目录一起分发。

如需在 Blender 里检查网格，在导入后运行下面的命令。生成的 `Unreal/Bake/Showroom.blend` 放置白衫主角、六种动物和七名首领，附带骨架与贴图。切换至材质预览或渲染视图查看，光照以游戏实机为准。

```powershell
& 'C:\Program Files\Blender Foundation\Blender 4.3\blender.exe' -b --factory-startup -P .\Unreal\Tools\showroom.py
```

## 资产与运行时

- `Tools/foundry.py` 和 `props.py` 负责拱顶、墙体、水泵和道具。`menagerie.py` 与 `champions.py` 分别构建动物和人形首领。`finish.py` 生成法线、粗糙度、釉面字牌与布纹。
- `keeper.py` 和 `tailor.py` 读取角色源网格，保留骨骼和形象，按长边细分，在绑定姿势下重新雕刻布褶与关节，并分离织物、皮肤和头部材质。`portrait.py` 沿头皮曲面生成短发和发梢，眼部使用独立的虹膜坐标。
- `import_station.py` 负责 FBX、贴图、材质和音频导入。游戏使用 Lumen、虚拟阴影贴图、Nanite 和 Chaos。实际渲染路径由平台和显卡决定。
- `duels.py` 由经典版招式数据生成 `Patterns.inl`。招式的间隔、距离、角度、威力和提示颜色共用原始数据。命中规则、相机和动画由 UE 代码处理。
- `Source/SewerShift` 下的 Foundry、Keeper、Circuit、StationHUD 分别实现关卡、角色、战斗和界面。经典版由仓库根目录的 Godot 工程独立导出。

### 重新生成数据

- `Build.ps1 -Godot <Godot 4.5.1 控制台程序路径>` 会用 `transfer.gd` 读取原版封面、徽标、贴纸、改装树和动作。首次构建前先运行 Godot 的 `--headless --import`。
- `Cartridges.inl` 和 `Performance.inl` 已随源码提供。当改动原始动作或改装树时，先运行 `transfer.gd`，再运行 `py Unreal/Tools/station_library.py <动捕目录>`。该目录包含来自 CMU Graphics Lab 的 `07_01.amc` 和 `09_01.amc`。动作由步态采样、腿部双骨骼求解和位移驱动组合而成。
- `Form.npz` 是衣物拟合与腕指权重数据。用 MakeHuman 基础资源中的 `base.obj`、`asian-male-young.target` 和 `default_weights.mhw` 放在同一个目录，运行 `py Unreal/Tools/prepare_form.py <该目录>` 可重建。布料约束在 Blender 构建期求解。
- `-RenderOffscreen -ShiftProbe=<英文绝对目录>` 生成验证报告和界面截图。再加 `-StationFilm` 可录制 960 个固定时间步的动作画面。探针使用预设场景并关闭存档和声音。
