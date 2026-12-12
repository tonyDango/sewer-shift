# 主角设定图拟合 · v5.2

[keeper52.blend](keeper52.blend) 保存了本版的可编辑网格和已打包的贴图。用 Blender 4.3 打开，切换到材质预览可以检查贴图。手指、鞋、其他服装和动作由 Godot 装配，游戏内的头发、眼镜、眨眼和光照以更衣室的显示为准。可以直接从 `character/` 读取已经导出的两个 GLB。

## 模型与材质

- [fit.py](fit.py) 从 v5.1 头部的原始经纬网格读取截面，按设定图坐标分别拟合颅顶、耳后、面中、嘴唇、牙弓、下颌和衣领。短发沿重建后的曲面生长。手和鞋沿用游戏中的程序化结构。
- [project.gd](project.gd) 与 [project.gdshader](project.gdshader) 是离线烘焙工具。将拟合网格按 UV 展开，利用正、侧、背和斜角视图的局部采样生成一张 3072 × 1536 的固定贴图。游戏运行时无需参考图。
- 头部第二套 UV 保存帽子内侧的横截面。眼睛、眼睑和发束也各自使用第二套 UV，请在再导出时保留。更换发型后应检查白红帽、头巾与眼镜腿。

## 重新制作

原始设定图包含人像，未随源码分发。已有贴图和网格可以直接使用。要重新标定，需在工程外准备一个独立目录，放入 v5.1 的 `shift_portrait.glb`、`shift_uniform.glb`，以及获得授权的三视图 `ref.png` 和斜角图 `oblique.png`。这里使用的图板均为 1536 × 1024。其他图板需要同步调整像素坐标、局部权重和遮挡范围。

1. 将 `fit.py` 复制到工作目录。用 Blender 后台执行 `blender -b --factory-startup --python-exit-code 1 --python fit.py -- <工作目录> neutral`，将输出中的 `export/shift_portrait.glb` 复制为工作目录中的 `neutral.glb`。
2. 将环境变量 `OUTFIT_DIR` 设为工作目录的绝对路径。用带图形设备的 Godot 4.5.1 执行 `godot --path <游戏工程> -s <project.gd 的绝对路径>`。检查生成的 `atlas.png`。
3. 再执行第一步的 Blender 命令，去掉末尾的 `neutral`。完整的 `keeper52.blend` 和两个游戏网格会写入 `export`。复制两个 GLB 到工程的 `character` 目录并重新导入，运行 `tools/wardrobe_entrance_test.gd` 检查贴图、换装和镜头。
