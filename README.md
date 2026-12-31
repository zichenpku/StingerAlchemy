# 蜂刺炼金术 · Stinger Alchemy

[在 Steam 创意工坊订阅 / Subscribe on Steam](https://steamcommunity.com/sharedfiles/filedetails/?id=3867299647) · **v0.2.1** · WhiteSatan

把蜂刺变成蜂蜜，做成能在受击时反刺的防具，或装进蜂刺枪麻醉敌人。

适用于《饥荒》单机版、巨人国、海难和哈姆雷特。游戏内物品说明为简体中文。联机版不适用。

<p align="center">
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3867299647"><img src="preview.jpg" width="360" alt="蜂刺炼金术：蜂蜜重组器、蜂刺头盔、蜂刺盔甲和蜂刺枪"></a>
</p>

## 安装

- **Steam**　打开[工坊页面](https://steamcommunity.com/sharedfiles/filedetails/?id=3867299647)，订阅后在主菜单的 Mods 中启用并应用更改。
- **手动安装**　在 GitHub 点击 Code → Download ZIP。解压后将整个 `stinger_alchemy` 文件夹放进单机版游戏的 `mods` 目录。Mac 用户也可使用下方的安装脚本。
- 本地版和工坊版只启用一份。

![从左到右为重组器、盔甲、头盔和蜂刺枪](icons.png)

## 配方与解锁

| 名称 | 制作栏 | 解锁 | 材料 |
| --- | --- | --- | --- |
| 蜂蜜重组器 | 魔法 | 灵子分解器（三本） | 电子元件 × 1、石砖 × 1、活木 × 3、蜂刺 × 10 |
| 蜂刺盔甲 | 战斗 | 炼金引擎（二本） | 木甲 × 1、蜂刺 × 8 |
| 蜂刺头盔 | 战斗 | 炼金引擎（二本） | 猪皮帽 × 1、蜂刺 × 4 |
| 蜂刺枪 | 战斗 | 暗影操控器（四本） | 绳子 × 1、紫宝石 × 1、活木 × 2 |

**蜂蜜重组器**　拿起蜂刺，右键给予。每次收一根，每满两根掉落一份蜂蜜。检查建筑可看投料进度。余下的一根会随存档保留，锤拆时退还。若原版缺少通用电子元件配方，科学机器会提供 2 个金块和 1 个石砖的配方。

**蜂刺盔甲与头盔**　盔甲有 750 点耐久和 80% 减伤。头盔沿用当前游戏的猪皮帽防护、耐久和适用的防水参数。

穿戴蜂刺头盔或蜂刺盔甲时，杀人蜂不会仅因你靠近就主动追击你。主动攻击杀人蜂或蜂巢仍会引来反击。

> **防具无法阻止仇恨转移。** 实测中，即使同时穿戴头盔和盔甲，原本在追击其他目标的杀人蜂仍可能转而攻击你。

每次受击时，单件在半径 3 的范围内造成 20 点基础伤害，叠穿时合并结算 40 点。目标的防御仍然生效。反刺会避开玩家、随从、建筑、墙及没有参战的蜜蜂。

**蜂刺枪**　制作后为空枪。拿起一叠蜂刺，右键点击物品栏或地上的枪执行「给予」。每根装一发，最多 10 发。例如枪里有 7 发，拿 8 根蜂刺补弹，会装入 3 根并留下 5 根。名称显示余弹，检查物品也能查看。装满后不再收取，读档保留弹量。

装备后像使用麻醉吹箭一样攻击。每发射一次消耗一根，落空也消耗。使用游戏自带的麻醉吹箭弹体和睡意效果，跳过伤害结算。抗睡性高的目标可能需要多发。没有睡眠组件的目标不会消耗弹药。枪没有额外的耐久限制，打空后可以继续装填。

## English

Stinger Alchemy adds four craftable items to single-player Don’t Starve, including Reign of Giants, Shipwrecked and Hamlet. Item text is in Simplified Chinese. [Subscribe on Steam](https://steamcommunity.com/sharedfiles/filedetails/?id=3867299647) or copy `stinger_alchemy` into your game’s `mods` directory. Enable only one copy.

- **Honey Recomposer** · Give it two stingers, one at a time, for one honey.
- **Stinger Armor and Helmet** · Each piece deals 20 area damage when you take a hit, or 40 together. Killer Bees ignore your proximity, but **they can still switch targets and attack you**, even with both pieces equipped. Attacking them or their hive also provokes them.
- **Stinger Gun** · Right-click the gun with a stack of stingers to load up to 10 shots. Each shot acts like a Sleep Dart and deals no direct damage.

## Mac 本地安装与更新

1. 退出游戏，解压整个压缩包。在终端输入 `/bin/zsh` 和一个空格，将 `Install.command` 拖到终端窗口，再按回车。
2. 脚本会检查默认 Steam 游戏库。若已有本 Mod，会先将旧版复制到脚本旁边的 Backups 目录并校验。它不会写入游戏包，也不会改动游戏存档。
3. 在弹出的 Finder 窗口里选中新版整个 `stinger_alchemy` 文件夹，按 ⌘C。切换到 `mods` 窗口按 ⌘V。确认是已备份的旧版后，选 **Replace（替换）**。请勿将新版嵌套在旧版目录下或保留两份同时启用。
4. 等待终端提示 17 个文件核对通过。超过两分钟可重新运行脚本核对。启动游戏，在 Mods 中启用「蜂刺炼金术」并应用更改。建议先在测试世界试用。

非默认游戏库可在 Steam 中打开 Manage → Browse local files，右键 dontstarve_steam.app 选择 Show Package Contents，进入 Contents/mods。先将老版复制到游戏目录外备份，再复制新版文件夹。需要回退时，退出游戏，将备份中的 stinger_alchemy 放回原位。旧版无法识别新增装备，请保留升级前的存档备份。

## 快速验证

在测试世界的控制台逐行执行。

```lua
c_give("ws_stinger_helm")
c_give("ws_stinger_armor")
c_give("ws_stinger_gun")
c_give("stinger", 12)
c_spawn("ws_honey_recomposer")
```

- 先给枪装满 10 发，检查手里剩余 2 根。将这 2 根依次交给重组器，确认掉落一份蜂蜜。
- 对可睡眠的目标射击，观察麻醉效果与余弹。保存再载入，确认余弹相同。打空后重新装填。
- 分别单穿、叠穿并受到近战攻击，观察反刺。到蜂巢附近测试中立，再主动攻击测试仇恨。
- 检查物品栏、地面和穿戴外观，特别是人物转身时的帽沿和手持枪位置。

## 美术与开发

`art/` 内含四张透明 PNG 原画及头盔、盔甲的侧背面图。游戏仅需 `stinger_alchemy/`，其中已包含编译后的图标、动画与穿戴资源。保留原有的物品标识和重组器存档字段。

在项目根目录运行 `node tools/assets.js` 可重新编译美术资源，需 macOS、Node.js 以及 Xcode Command Line Tools。`node tests/check_assets.js` 检查打包格式并从实际纹理解码生成 icons.png。

`LUA=/path/to/lua5.1 /bin/zsh tests/run.zsh` 在默认游戏库的 Lua 脚本上运行测试。可将游戏的 Contents/data 路径作为第一个参数传给脚本。测试模拟引擎、场景对象与事件，无法验证游戏内实际渲染和鼠标操作。
