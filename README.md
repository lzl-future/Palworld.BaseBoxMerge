<img align="right" width="104" src="BaseBoxMerge/thumbnail.png" alt="Base Box Merge">

# Base Box Merge · 基地储物整理

**在终端旁放一个投放箱，回家后按一次 Alt+K。** 模组会按箱子的 **V 筛选规则**，把材料送进更专用的普通箱，合并零散堆。装不下的物品留在原箱，角色背包保持原样。

[下载 Windows 版](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-Local.zip) · [安装与更新](#安装与更新) · [分配规则](#专精优先) · [发布记录](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases)

**v1.0.0** · Windows x64 · Steam《幻兽帕鲁》1.1 · 工坊版 UE4SS · 仅限关闭多人的单人世界

> [!IMPORTANT]
> **Alt+J 只打开预览，Alt+K 会直接搬运。** 结果随游戏保存。首次使用建议先备份 `%LOCALAPPDATA%\Pal\Saved\SaveGames`，并从预览开始。

![整理预览，显示箱子数量、物品来源、件数和目标箱格](art/panel.png)

*界面图由模组绘制代码和模拟数据生成。游戏中会显示你自己的箱名、格号和库存。*

## 第一次整理

1. **准备投放箱。** 在基地终端旁放一个普通箱，按 **V** 保持允许全部分类。所有允许全部分类的普通箱都参与投放，位置由你决定。
2. **指定用途。** 另找两个普通箱，按 V 让一个只收木材，另一个收木材、石材和矿石。给箱子起名，更容易在预览里识别。
3. **放入材料。** 把身上的材料存进投放箱，关掉箱子、终端和背包界面。角色留在当前基地内。
4. **查看计划。** 按 **Alt+J** 查看「预计搬运」。点击「留在原箱」查看原因，点击「箱子概览」比较整理前后的格数。更改 V 设置后点「重新预览」。
5. **执行。** 核对物品和去向，点击左下角「执行整理」，等到「整理完成」。以后可以直接按 **Alt+K**，使用上次选择的方案。

## 专精优先

同一种物品可以进好几个箱子时，按单品勾选的箱子优先于分类箱。同一种筛选方式下，允许的选项越少，优先级越高。专箱放满后，余量才进入范围更宽的箱子。

假设三个箱子里共有 120 件木材，木材专箱还能装 100 件。

| 箱子 | V 规则 | 整理前 | 整理后 |
| --- | --- | ---: | ---: |
| 终端旁的投放箱 | 全部分类 | 85 | **0** |
| 木材专箱 | 仅木材 | 0 | **100** |
| 综合材料箱 | 木材、石材、矿石 | 35 | **20** |

先从投放箱搬入 85 件，再从综合材料箱取出 15 件补满专箱。预览中的「归拢」表示把已有的合规库存移进更专用的箱子。「合并」表示把零散堆放在一起。

**专精程度相同时，先补同种物品的零散堆，再使用空格。** 你可以选择以下方案。

| 方案 | 如何分配空格 |
| --- | --- |
| 按容量比例 | 考虑箱子总格数和现有库存，尽量整堆分配 |
| 大箱优先 | 先用格数多的箱子 |
| 小箱优先 | 先用格数少的箱子 |

投放箱之间不会互相转存。原箱内的余量可以合并。如果调整过 V 设置，原本放错位置的材料也会尝试转移到合适的箱子。没有空格时不会强制交换两种物品。

## 快捷键

| 默认按键 | 功能 |
| --- | --- |
| **Alt+J** | 打开或收起预览面板 |
| **Alt+K** | 按当前方案直接整理 |
| **↑ / ↓** | 切换同等专精时的分配方案 |
| **← / →**、**PgUp / PgDn** | 切换明细或翻页 |
| **Esc** | 取消改键或关闭面板 |

在右上角「快捷键设置」选择操作、修饰键和字母或数字，点击「保存并生效」。担心误触可以停用一键整理，只保留面板操作。配置保存在 `%LOCALAPPDATA%\Pal\Saved\Config\BaseBoxMerge.ini`。重装后会沿用本机设置。

<details>
<summary>查看快捷键设置面板</summary>

![改键面板，支持分别设置打开面板与一键整理](art/keyset.png)

</details>

## 安装与更新

1. 订阅 [Steam 创意工坊的 UE4SS](https://steamcommunity.com/sharedfiles/filedetails/?id=3625223587)。在《幻兽帕鲁》的「选项 → 模组管理」启用它，启动一次后退出到桌面。多个模组可以共用这一份加载器。
2. 下载 [BaseBoxMerge-1.0.0-Local.zip](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-Local.zip)，解压到游戏目录以外的文件夹。`Workshop.zip` 留给工坊作者上传，GitHub 的 `Source code` 用于开发。
3. 在 Steam 库里右键游戏，选择「管理 → 浏览本地文件」，复制打开的 `Palworld` 文件夹路径。回到解压目录，打开 PowerShell，将下面的示例路径换成刚复制的路径。

```powershell
$game = 'D:\SteamLibrary\steamapps\common\Palworld'
.\Manage-BaseBoxMerge.ps1 -Game $game -Action Install
.\Manage-BaseBoxMerge.ps1 -Game $game -Action Status
```

安装后检查 `Enabled` 和 `Verified` 是否都为 `True`。 如果 Windows 阻止运行下载的脚本，先核对 [SHA256](https://github.com/lzl-future/Palworld.BaseBoxMerge/releases/download/v1.0.0/BaseBoxMerge-1.0.0-SHA256.txt) 和脚本内容。可以在 ZIP 文件的「属性」中选择「解除锁定」后重新解压。

**更新、停用与卸载**　先退出游戏，再将上面命令中的 `Install` 换成所需操作。更新时使用新包内的脚本。安装脚本只管理自己的模组目录。

| 操作 | 用途 |
| --- | --- |
| `Status` | 查看当前状态，不修改文件 |
| `Update` | 更新并保留启用或停用状态 |
| `Disable` / `Enable` | 暂停或重新启用本模组 |
| `Uninstall` | 移出本模组，保留 UE4SS 和个人设置 |

只保留一套 UE4SS。同一个模组请只选一种安装方式。旧版文件备份在游戏目录的 `BaseBoxMerge-Backups`。这里备份的是模组文件，游戏存档需单独备份。

## 常见问题

**其他基地会一起整理吗？** 每次只处理角色所在的自家基地，限当前已加载的普通储物箱。前往另一个基地后可以再次整理。各基地保留自己的 V 规则。不会跨基地搬运、调整角色背包或接管帕鲁搬运。

**为什么某些东西没动？** 先看「留在原箱」和「箱子概览」。全类型箱只向外投放，如果所有箱子都允许全部分类，只会在各自箱内合并。上锁、私有、冷藏、饲料和公会等特殊箱会跳过。食物、金币、帕鲁蛋、重要物品、不可堆叠物品、带独立状态或无法可靠分类的物品会留在原位。

**整理中途停止怎么办？** 每一笔都通过游戏的搬运接口提交，再核对来源和目标。箱格、归属或 V 规则发生变化时可能停止。请留在基地，避免同时操作相关箱子。点击「停止整理」或关闭面板会停止后续请求，已发出的请求可能完成。检查库存后重新预览即可。

**快捷键没有反应？** 先确认多人模式已关闭，收起其他菜单。检查游戏目录 `Mods\NativeMods\UE4SS\UE4SS.log` 中的 `[BaseBoxMerge] ready`，其中会列出实际绑定。UE4SS 与游戏本身都可能占用组合键。

## 项目资料

[源码与测试](docs/Development.md) · [工坊上传说明](Workshop.md) · [提交问题](https://github.com/lzl-future/Palworld.BaseBoxMerge/issues)

由 [lzl-future](https://github.com/lzl-future) 维护。独立的非官方 Lua 模组，只依赖工坊版 UE4SS。
