# 项目交付约定

项目维护者要求每次完成游戏更新时同步发布到 `tonyDango/sewer-shift`。若维护者已指定版本号，使用指定版本。否则沿用现有版本序列。若当次请求明确只做本地原型或预览，按当次请求交付。

1. 同步更新 `project.godot`、README 的下载链接和 `RELEASES.md`。
2. 用工程指定的 Godot 版本导入并验证受影响的玩法，导出 Windows x86-64 程序，解压运行一次发行包。
3. 将源码提交到主分支并创建新的 `v版本号` 标签。在 GitHub Release 附上 `SewerShift-v版本号-windows-x86_64.zip` 和 `SHA256SUMS.txt`。游戏 ZIP 内包含程序、安装方法和许可文件。
4. 公开发布后核对标签、附件和校验值，向维护者提供该版本的下载链接。
