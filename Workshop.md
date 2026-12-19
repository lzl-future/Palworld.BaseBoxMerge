# Base Box Merge · 基地储物整理 · 创意工坊发布指南

[下载 Pocketpair 官方上传器](https://github.com/pocketpairjp/PalworldModUploader/releases) · [官方操作说明](https://github.com/pocketpairjp/PalworldModUploader/blob/main/PalworldModUploader/docs/en/03-ModUploader.md) · [幻兽帕鲁工坊](https://steamcommunity.com/app/1623730/workshop/) · [下载本项目工坊包](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-Workshop.zip)

## 上传前核对

| 项目 | 值 |
| --- | --- |
| 建议条目标题 | Base Box Merge · 基地储物整理 |
| 游戏内名称 | Base Box Merge |
| PackageName | `BaseBoxMerge` |
| 版本与作者 | `1.0.0` · [lzl-future](https://github.com/lzl-future) |
| 安装类型 | 客户端 Lua，目标 `./Scripts` |
| 依赖 | `UE4SSExperimentalPW` · [UE4SS 工坊条目](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587) |
| 封面 | [thumbnail.png](BaseBoxMerge/thumbnail.png)，512 × 512 |
| 展示图 | [整理预览](art/panel.png) · [改键](art/keyset.png) |

展示图使用模拟数据。上传时可在说明里标注「界面预览，示例数据」。本模组只包含 Lua 运行脚本。

## 首次上传与后续更新

1. 登录用于发布的 Steam 账号。先把 `BaseBoxMerge-1.0.0-Workshop.zip` 解压到临时目录，确认根目录能直接看到 `Info.json`、`Scripts` 和封面。玩家安装包、源码和校验文件留在外面。
2. 启动官方 Palworld Mod Uploader。检查 `Workshop Content Directory` 指向该 Steam 库下的 `steamapps\workshop\content\1623730`。
3. **正式创建会在 Steam 注册空条目。** 首次发布点击 `Create New Mod` 并选 Lua。只想本地试装时按住 Shift 再点，该目录没有发布编号。更新已有条目时选择原项目，保留它自己的 `.workshop.json` 和 Published ID，避免重复创建。
4. 将解压后的内容放入项目根目录，替换模板文件。保留上传器创建的 `.workshop.json`，不要把它放进 GitHub 或分发包。重新选择项目，核对上表项目、`DebugMode=false`、客户端 Lua 安装规则，再保存 `Info.json`。
5. 测试前请先移出同名本地安装，保留 UE4SS 和自定义设置。启动游戏，在「选项 → 模组管理」启用依赖和本项目，在单人测试世界按 Alt+J，检查 V 规则、归拢方向和终止行为。在测试箱完成一次搬运并核对总数。
6. 通过测试后使用 `Upload To Steam`，填写更新说明。打开上传器返回的工坊页面，检查标题、简介、截图和可见性。将 [UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587) 设为必需物品。首次上传建议先限制可见性，完成订阅安装验证后再公开。
7. 记录 Steam 返回的条目链接。后续更新沿用同一个 Published ID，递增 `Info.json` 的版本号。请勿重复使用其他模组的编号。

注册与上传步骤见 [Pocketpair 的上传器文档](https://github.com/pocketpairjp/PalworldModUploader/blob/main/PalworldModUploader/docs/en/03-ModUploader.md)。上传器下载页、工坊首页和单个模组的订阅链接用途不同，后者须在 Steam 注册条目后才能取得。

## 首发更新说明

v1.0.0 首发。支持按 V 规则整理当前基地、专精优先、同种合并、三种分配方案、预览与自定义组合键。

## 可复制到 Steam 的介绍

```text
[h1]Base Box Merge 基地储物整理[/h1]
终端旁留一个投放箱，回家把材料放进去，关掉箱子，按 Alt+K。基地里的普通箱会按照你用 V 设置的规则接收材料。模组只在你操作时运行，角色背包保持原样。

[h2]先填专箱，再用综合箱[/h2]
木材专箱和综合材料箱都能收木材时，木材先进入专箱。综合箱原有的木材也会向专箱归拢。单品筛选先于分类筛选，同种筛选下勾选越少越优先。专精相同可以按容量比例、大箱优先或小箱优先分配，放不下的余量留在原箱。

[h2]第一次整理[/h2]
[list]
[*]启用下方的 UE4SS 依赖和 Base Box Merge，进入关闭多人的单人世界。
[*]保留一个允许全部分类的普通箱，给其他箱子按 V 设置要收的物品。
[*]留在自己的基地，关闭箱子和其他菜单。按 Alt+J 核对来源和目标，点「执行整理」。
[*]Alt+K 直接执行，Esc 关闭面板。右上角可改键，也可以停用直接整理。
[/list]

[b]仅处理当前基地。[/b] 上锁箱、冷藏箱、饲料箱等特殊容器会跳过。食物、金币、帕鲁蛋和不可堆叠物品等保留在原位。结果随游戏保存，停止时已经完成的操作会保留。请先备份存档。

仅适用于 Windows x64 版《幻兽帕鲁》1.1 本地单人世界。请避免同时安装同名本地版和工坊版。非官方模组。

[url=https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587]UE4SS 依赖[/url]  ·  [url=https://github.com/lzl-future/Palworld.BaseBoxMerge]源码和使用说明[/url]  ·  [url=https://github.com/lzl-future/Palworld.BaseBoxMerge/issues]反馈问题[/url]
作者 [url=https://github.com/lzl-future]lzl-future[/url]
```
