# Base Box Merge · 从源码构建与验证

[项目首页](../README.md) · [工坊打包说明](../Workshop.md) · [1.0.0 发布说明](Release-v1.0.0.md)

在 Windows x64 上使用 Python 3.11 或 3.12 和 PowerShell。以下命令在 [GitHub 仓库](https://github.com/lzl-future/Palworld.BaseBoxMerge) 根目录执行。直接使用现成 Local 包的玩家无需 Python 或编译器。

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r tests\requirements.txt
.\.venv\Scripts\python.exe tests\run.py
```

## 模块分工

- `bbm_world.lua` 确认单人环境。`bbm_read.lua` 读取当前基地已加载普通箱、V 规则及物品快照。
- `bbm_rules.lua` 定义单品与分类范围的优先级。`bbm_plan.lua` 在快照副本上预演归拢、同种合并和余量留存。这个阶段不会发送搬运请求。
- `bbm_execute.lua` 开始前复核快照，逐笔调用游戏的格子搬运接口。核对两端数量后才进入下一笔。遇到不一致或超时会停止，避免自动重发。
- `bbm_keys.lua` 保存本机快捷键和分配方案。`bbm_controller.lua` 让快捷键与面板共用同一套执行逻辑。`main.lua` 注册按键，启动时不整理库存。

离线套件包含 5,000 组计划回放和 1,200 组混合筛选用例。检查物品总量、堆叠上限、禁止向通用箱转存、更专用的目标是否尚有空间、重复执行有无多余搬运，以及改键、单人环境与状态变化。

## 打包与验证

```powershell
.\.venv\Scripts\python.exe tests\package.py
.\tests\Test-Installer.ps1
```

打包脚本只收录清单内的文件，输出到 `dist`。Workshop ZIP 以 `Info.json` 和 `Scripts` 为根。Local ZIP 同时提供安装脚本和说明。脚本检查依赖、版本、封面尺寸、压缩包完整性和文件内容，并输出 SHA256。请勿使用 Python 的 `-O` 模式跳过检查。

安装测试使用独立的模拟游戏目录。从 Local ZIP 解压运行，覆盖启停、更新、备份、卸载和同名目录保护。 离线测试无法代替游戏内验证。新版本发布前还应在关闭多人的测试世界验证首次启动、打开和关闭面板、一次可核对的实际操作，以及重新进入后的状态。

运行 `.\tests\Render.ps1` 可重新生成 `art` 内的模拟界面和项目封面。 渲染脚本调用 PATH 中的 `python`，请先激活已安装 lupa 的虚拟环境。图片来自模组绘制代码及测试数据。

## 参考

[UE4SS Lua API](https://docs.ue4ss.com/dev/lua-api.html) · [Palworld Mod Uploader 技术说明](https://github.com/pocketpairjp/PalworldModUploader/blob/main/PalworldModUploader/docs/en/04-Tech.md) · [工坊 UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587)
