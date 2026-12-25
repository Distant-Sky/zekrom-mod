# Zekrom

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE)

## 这是什么 / What is this

这是来自《宝可梦》系列的黑龙捷克罗姆，现已加入地下室豪华套餐！初始自带：3黑心的红心体质，亮灯泡，还有飞行功能以及专属主动交错闪电！初始攻击方式为近战的爪击，拥有强大的群攻能力，且具备更加强大的道具兼容能力！

This is Zekrom, the Deep Black Pokémon — now joining the basement roster!
Starting loadout: three black-heart containers, a lit bulb, flight, and the
exclusive active Fusion Bolt. The default attack is a melee claw with strong
area coverage and unusually deep item compatibility.

---

## 要求 / Requirements

该mod需要忏悔龙（repentogon rep+）和忏悔+DLC。

This mod requires REPENTOGON (Rep+) and the Repentance+ DLC.

| 项目 / Item | 说明 / Detail |
|---|---|
| 游戏 / Game | The Binding of Isaac: Repentance+ |
| 框架 / Framework | [REPENTOGON](https://repentogon.com/) 1.1.3a 或更高 / or newer |
| 可选 / Optional | External Item Descriptions（用于描述文本 / for the description entries） |

---

## 特性 / Features

### 电能系统 / Energy System

隆重介绍黑龙独特的电能系统！电能可以一定程度上提升黑龙的攻击、射速、幸运属性，清理房间拾取电池获取更多电能来增幅战斗能力，在主动道具充能不足时还会自动用来充电！

Introducing Zekrom's unique energy system! Energy grants a degree of Attack,
Tear Rate and Luck. Clearing rooms and picking up batteries builds more energy to
amplify combat power, and it is also spent automatically to recharge actives that
are running low.

### 交错闪电 / Fusion Bolt

然后是我们的专属副手主动交错闪电！具有兆极电压特性的黑龙可以用交错闪电无视大部分怪物的特殊能力直接造成伤害！作为随时间充能的主动，第一次在房间使用可以获得类似于雅各布天梯的传导电弧效果，爪击进一步强化群攻能力~而第二次使用则会直接锁定血量最高的敌人造成大量伤害！配合蓄电池、锋利插头、车载电池使用更佳~拥有雅各布天梯时还可以解锁隐藏模式......

And then there's the exclusive secondary active, Fusion Bolt! With the Teravolt
ability, Zekrom can use Fusion Bolt to deal damage directly, ignoring most
enemies' special defenses. As a timed-charge active, its first use in a room
produces a chained arc similar to Jacob's Ladder and further strengthens the
claw's area coverage; the second use instead locks onto the highest-HP enemy and
deals heavy damage. Pairs especially well with The Battery, Sharp Plug and Car
Battery. Holding Jacob's Ladder unlocks a hidden mode...

### 爪击 / The Claw

近战挥爪取代泪弹。挥击方向跟随瞄准，命中前方扇形而非单点。

The melee claw replaces tears. Swing direction follows your aim, and it hits in a
short arc rather than a single point.

### 角色 / Character

选人界面美术、立绘、Boss 名牌与死亡界面。

Character select art, portraits, boss name plate and death screen.

### 模组集成 / Mod Integration

可选的 [EID](https://github.com/wofsauge/External-Item-Descriptions) 支持：为所有被本 mod 改动的道具、饰品与角色信息提供描述。

Optional [EID](https://github.com/wofsauge/External-Item-Descriptions) support:
item, trinket and character descriptions for everything this mod changes.

---

## 安装 / Installation

1. 先安装 REPENTOGON，确认游戏能带它正常启动。
2. 从 [Releases](https://github.com/Distant-Sky/zekrom-mod/releases) 下载最新的 `zekrom_mod_<版本号>.zip`。
3. 解压，使 `metadata.xml` 与 `main.lua` 直接位于 `.../The Binding of Isaac Rebirth/mods/zekrom/` 下。
4. 启动游戏，在选人界面选择 Zekrom。

1. Install REPENTOGON first and confirm the game runs with it.
2. Download the latest `zekrom_mod_<version>.zip` from
   [Releases](https://github.com/Distant-Sky/zekrom-mod/releases).
3. Extract it so that `metadata.xml` and `main.lua` sit directly inside
   `.../The Binding of Isaac Rebirth/mods/zekrom/`.
4. Launch the game and pick Zekrom from the character select screen.

文件夹名不必叫 `zekrom`，但保持这个名字会让更新更简单——只要替换这一个文件夹的内容即可。

The folder name does not have to be `zekrom`, but keeping it makes updates
simpler: replacing the contents of that one folder is enough.

---

## 兼容性 / Compatibility

本 mod 的核心是**取代泪弹攻击**，但实现方式并非制造一个新的攻击方式，而是开发出一个独特的附带攻击。因此所有以泪弹为前提的道具都需要单独处理。分为两类：

1. **改造型**——道具仍然有效，但效果被翻译到爪击上（伤害、体型、射速、命中特效等）。
2. **覆盖型**——道具直接取代爪击，恢复为原版行为。例如：胎儿博士、硫磺火、史诗胎儿博士、妈妈的菜刀、科技 X、英灵剑、剖腹产。

This mod's core is **replacing the tear attack**, but not by inventing a new
attack type — rather by developing a distinct secondary attack. Items that assume
tears therefore need to be handled individually. Two broad categories exist:

1. **Modified** — the item still works, but its effect is translated onto the
   claw (damage, size, fire rate, on-hit procs, and so on).
2. **Overriding** — the item replaces the claw outright and vanilla behaviour
   takes over. Examples: Dr. Fetus, Brimstone, Epic Fetus, Mom's Knife, Tech X,
   Spirit Sword, Caesarean Section.

---

## 美术与致谢 / Artwork and Credits

角色美术、服装、立绘、UI 元素与爪击特效**部分由作者原创**；部分辅助贴图**取自公开的 sprite 资源站点**。

Character art, costumes, portraits, UI elements, and the claw effect are **in
part original work by the mod author**. Some auxiliary sprites are **sourced from
publicly available sprite resources**.

如果你认出自己的作品在这里且未被正确署名，请开一个 issue，会补上署名或替换掉。

If you recognise your own work here and believe it is used without proper
attribution, please open an issue and it will be credited or replaced.

《以撒的结合》及相关素材版权归 Edmund McMillen 与 Nicalis, Inc. 所有。本项目为同人作品，与其无隶属关系，也未获其背书。

*The Binding of Isaac and all related assets are property of Edmund McMillen and
Nicalis, Inc. This is a fan project and is not affiliated with or endorsed by
them.*

---

## 许可 / License

自 0.10.19 起，本仓库的源代码与原创美术以 **MIT + No Capture License（MITNC-1.1）** 发布。
除「被排除方（Excluded Party）」外，任何人都可以免费使用、复制、修改、合并、发布、分发、再许可和销售本作品。
被排除方指：训练公开数据上的通用 AI 模型、同时对公众限制科学研究、或把前沿模型设为 VIP 门槛的 AI 实验室及其关联方、员工和自动化系统。
（注意：MITNC 的 NC 是 **No Capture**，不是非商业限制；普通商用不受限。）完整条款见 [LICENSE](LICENSE)。

The source code and original artwork in this repository are released under the
**MIT + No Capture License (MITNC-1.1)** from 0.10.19 on. Every party other than
an Excluded Party may use, copy, modify, merge, publish, distribute, sublicense
and sell the work. Excluded Parties are AI labs that train general-purpose
models on public works while restricting public research or VIP-gating frontier
models, together with their affiliates, staff and automated systems. (Note:
"NC" means **No Capture**, not non-commercial — ordinary commercial use is
allowed.) See [LICENSE](LICENSE) for the full terms.

0.10.18 及之前的版本按当时的 **MIT** 许可发布。

Releases up to 0.10.18 were published under the **MIT** license that applied at
the time.

第三方贴图版权仍归其原作者所有，按各自条款在此使用。

Third-party sprites remain the property of their original authors and are used
here under their respective terms.

---

## 反馈问题 / Reporting Issues

请提供以下信息：

- mod 版本（日志或 `metadata.xml` 里显示的）
- REPENTOGON 是否正常加载
- 出问题时手上持有什么道具（部分交互是道具专属的）

游戏日志 `Documents/My Games/Binding of Isaac Repentance+/log.txt` 对任何崩溃或 Lua 报错都是最有用的材料。

Please include:

- the mod version shown in the log or `metadata.xml`
- whether REPENTOGON was loaded correctly
- what you were holding at the time (some interactions are item-specific)

The game log at `Documents/My Games/Binding of Isaac Repentance+/log.txt` is the
most useful artifact for any crash or Lua error.