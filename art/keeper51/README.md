# v5.1 · 主角工作文件

在 Blender 4.3 中打开 [keeper51.blend](keeper51.blend) 即可检查头部、眼镜、发束、白衫、前臂和工装裤的独立网格。这里保存的是建模用的装配姿势。手指、鞋、其他服装、工具和动作由 Godot 装配。眼睛、皮肤和织物的最终材质也在游戏中渲染。

## 生成网格

1. 在项目外准备一个空目录。从 [v5.0 的角色目录](https://github.com/tonyDango/sewer-shift/tree/v5.0/character) 取出 `shift_portrait.glb` 与 `shift_uniform.glb`，放进该目录。脚本依赖原版环线顺序和 UV，重复输入 v5.1 网格会破坏对应关系。
2. 把 [sculpt.py](sculpt.py) 复制到同一目录。为兼容 Windows 上的 Blender 命令行，推荐使用仅含英文的工作路径。
3. 切换到该工作目录，执行下面的命令。输出写入 `export` 子目录，重复执行会覆盖其中的同名文件。

```powershell
& "C:\Program Files\Blender Foundation\Blender 4.3\blender.exe" -b --factory-startup --python-exit-code 1 --python sculpt.py -- (Get-Location).Path
```

4. 将两个输出的 GLB 复制到工程的 `character` 目录，用 Godot 4.5.1 导入。保留项目中的导入设置，尤其是头部网格的第二套 UV 和精度设置。

## 游戏内检查

从更衣室选择原装白衫，依次点击「近看」「特写」，拖动人物检查双侧。进入有帽子的造型后，外层短发应被收起，切回白衫后恢复。眼睑第二套 UV 存储闭合行程，发束第二套 UV 存储各束的色调和相位。自动检查见 [换装测试](../../tools/wardrobe_entrance_test.gd)。
