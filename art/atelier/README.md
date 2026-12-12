# 主角全身骨骼和更衣室 · v5.9

游戏直接加载 [十六套服装](../../character/outfits/) 和 [头部](../../character/shift_portrait.glb)。每套 GLB 都有完整的骨架、权重、衣服、手和鞋。各套装采用相同的绑定坐标和骨骼名，共用战斗动作，更衣室为每套服装单独编排登场动作。头和眼镜保留 v5.6 的比例，沿用独立的眨眼和发型材质。

## 在 Blender 打开

需要修改一套时，直接导入对应的 GLB 即可。要同时检查所有服装，在仓库根目录用 Blender 4.3 运行以下命令。输出路径请选一个尚未使用的文件名。

```powershell
blender -b --factory-startup --python-exit-code 1 --python art/atelier/studio.py -- "$env:TEMP/keeper-studio.blend"
```

打开生成的文件。大纲中保留 `Keeper` 骨架和 `Portrait`，逐一切换编号服装集合的可见性。每个集合内有身体和左右臂三件蒙皮网格，另有随头骨移动的帽饰。切换姿势模式并打开叠加层即可检查手指和关节。材质预览使用顶点色和烘焙阴影，眼镜、发束压缩、衣料光照和动态姿势以 Godot 更衣室为准。遇到 Windows 路径字符编码问题时，可将工程放在纯英文路径运行 Blender。

## 重新裁剪和导出

在 Python 3.12 环境中运行。仅使用已有的游戏资源无需安装这些工具。

```powershell
py -m pip install numpy scipy Pillow embreex scikit-image fast-simplification
py art/atelier/foley.py
py art/atelier/grain.py
py art/atelier/tailor.py
```

- [couture.py](couture.py) 生成兔耳、燕尾裙、缎面绑带、礼服驳领和胸花等新裁片。[foley.py](foley.py) 按登场节拍合成音效，输出到 `audio/atelier/`。
- [entrance_clips.gd](../../wardrobe/entrance_clips.gd) 记录每个动作的重心、朝向、躯干和手脚目标。[entrance_motion.gd](../../wardrobe/entrance_motion.gd) 求解关节与缓动曲线。[showpieces.gd](../../wardrobe/showpieces.gd) 按相同时间轴绘制纸牌、玫瑰、彩带等道具。
- [tailor.py](tailor.py) 从横截面生成面料、褶皱、衣缝、袋盖和鞋面。原有服装的纹章、配件和帽型来自 [wardrobe](../wardrobe/) 内的纸样。单独重建一套可在命令末尾加 `noir` 等服装 ID。指定环境变量 `CUT_DIR` 可把试样输出到工程外。
- [anatomy.py](anatomy.py) 构造从前臂延伸到指尖的连续曲面。先在腕部局部坐标系内融合掌垫、指蹼与指节，再提取等值面，简化、平滑并检查封闭性。指尖 UV 定位甲床和关节纹，顶点色的透明通道控制指背细节。
- [skeleton.py](skeleton.py) 写入 59 根骨骼和逆绑定矩阵。每个顶点至多受四根骨骼影响。局部遮蔽默认每个顶点采样 40 条射线。可将 `RAYS` 设为 0 快速检查形状。
- [grain.py](grain.py) 生成循环采样的皮纹、色差和绒毛数据。第一套 UV 指定布料坐标，第二套 UV 的两个分量分别保存材质编号和遮蔽值。修改网格时务必保留两套 UV、顶点色与顶点组。
- [hand_pose.gd](../../character/hand_pose.gd) 为两侧掌骨和各指关节计算放松及握持姿势。手掌和道具共享握柄坐标，水枪按较大的半径单独计算。头颈使用 [neck_socket.gd](../../character/neck_socket.gd) 保持领口位置，转头时通过皮肤着色器过渡到下颌。
- [keeper_rig.gd](../../character/keeper_rig.gd) 将游戏求解的关节位置传给骨架，分配前臂扭转、肘膝弯曲和抓握姿势。长衣摆随骨盆和大腿运动，衣褶由裁片形状和权重控制，未使用实时布料碰撞模拟。

## 复查

使用 Godot 4.5.1 在根目录导入后运行。测试包含全部套装的顶点权重、手指弯曲、持握和脚步、第一人称手臂、闪避残影与试穿动作。

```powershell
godot --headless --import
godot --headless -s res://tools/costume_test.gd -- --free-cursor
godot --headless -s res://tools/wardrobe_entrance_test.gd -- --free-cursor
```
