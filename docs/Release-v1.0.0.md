**Windows x64 · Steam《幻兽帕鲁》1.1 · 本地单人世界**

把材料存进基地的全类型箱，按 **Alt+J** 查看整理计划。确认目标后点「执行整理」。按 **Alt+K** 可以跳过预览直接执行。右上角可修改或停用快捷键。

## 下载

| 文件 | 用途 |
| --- | --- |
| [BaseBoxMerge-1.0.0-Local.zip](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-Local.zip) | **玩家下载**，包含本地安装脚本和说明 |
| [BaseBoxMerge-1.0.0-Workshop.zip](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-Workshop.zip) | 工坊作者使用的 Lua 项目，见[上传指南](https://github.com/lzl-future/Palworld.BaseBoxMerge/blob/v1.0.0/Workshop.md) |
| [BaseBoxMerge-1.0.0-SHA256.txt](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-SHA256.txt) | 核对两个 ZIP 文件的 SHA256 |

## 快速上手

1. 先备份存档。订阅并启用 [UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587)，运行一次游戏并退到桌面。
2. 解压 **Local** 包，在解压目录打开 PowerShell。把示例路径改成 Steam 中浏览本地文件时打开的游戏目录。
3. 运行 `.\Manage-BaseBoxMerge.ps1 -Game 'D:\SteamLibrary\steamapps\common\Palworld' -Action Install`。已安装本地版时使用 `Update`。
4. 在自己的单人基地里保留一个普通箱允许全部分类，其他箱按 **V** 设置筛选。关掉箱子后再打开整理面板。专精程度相同时，可选按容量比例、大箱优先或小箱优先。

**范围提醒**　每次处理当前基地的普通箱，跳过特殊箱和受保护物品。角色背包保持原样。整理结果随游戏保存，停止后已完成的搬运仍保留。

[完整 README](https://github.com/lzl-future/Palworld.BaseBoxMerge/tree/v1.0.0#readme) · [问题反馈](https://github.com/lzl-future/Palworld.BaseBoxMerge/issues) · [lzl-future](https://github.com/lzl-future)
