# Zekrom

以撒的结合：忏悔+ 的自定义角色 mod，基于 [REPENTOGON](https://repentogon.com/)。

A custom character mod for **The Binding of Isaac: Repentance+**, built on
[REPENTOGON](https://repentogon.com/).

---

## 这是什么 / What is this

Zekrom 用**黑龙爪击**取代了原本的泪弹攻击：瞄准、挥爪，命中前方一小片扇形范围内的所有目标。角色还拥有一套独立的**电能系统**，既作为电池为主动道具充能，也驱动专属的黑心血条。

Zekrom replaces the tear-based attack with a hand-driven **claw**: you aim, the
claw swings, and everything in a short arc in front of you takes damage. The
character also runs its own **energy meter**, which doubles as a battery pool for
active items and drives a custom black-heart health bar.

> **必须安装 REPENTOGON。** 在原生忏悔+ 下无法加载。
>
> **Requires REPENTOGON.** This mod will not load on vanilla Repentance.

---

## 特性 / Features

### 爪击 / The Claw

完全取代泪弹。挥击方向跟随瞄准，命中前方扇形而非单点。
蓄力攻击：按住蓄力，松手释放更重的一击。

Replaces tears entirely. Swing direction follows your aim, and the claw hits in a
short arc rather than a single point.
Charge attacks: hold to build up, release for a heavier swing.

### 电能系统 / Energy System

一套独立的电能条，通过清房间和特定道具事件积累。
自动用于给主动道具充能，让主动道具更频繁可用。
部分道具会提升上限或获取速率。

A separate energy meter, filled by clearing rooms and by specific item events.
Spent automatically to recharge your active item, so a charged active is
available more often.
Several items expand the cap or the gain rate.

### 角色 / Character

专属黑心血条。
专属的选人界面美术、立绘、Boss 名牌与死亡界面。
结局保护，确保 Dogma、祸兽、宝箱结局等剧情流程不会被自定义攻击路径破坏。

Custom black-heart health bar.
Custom character select art, portraits, boss name plate, and death screen.
Ending protection so story sequences (Dogma, The Beast, chest endings) are not
broken by the custom attack path.

### 模组集成 / Mod Integration

可选的 [EID](https://github.com/wofsauge/External-Item-Descriptions) 支持：为所有被本 mod 改动的道具提供描述。

Optional [EID](https://github.com/wofsauge/External-Item-Descriptions) support:
item descriptions for everything this mod changes.

---

## 要求 / Requirements

| 项目 / Item | 说明 / Detail |
|---|---|
| 游戏 / Game | The Binding of Isaac: Repentance+ |
| 框架 / Framework | [REPENTOGON](https://repentogon.com/) 1.1.3a 或更高 / or newer |
| 可选 / Optional | External Item Descriptions（用于描述文本 / for the description entries） |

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

## 爪击的行为 / How the Claw Behaves

| 情况 / Situation | 结果 / What happens |
|---|---|
| 常规 / Normal | 按下攻击键，爪击朝瞄准方向挥出 / Claw swings toward your aim on the fire key |
| 蓄力 / Charged | 按住蓄力，松手打出更强一击 / Hold the fire key, release for a stronger swing |
| 持有取代泪弹的道具 / Holding a tear-replacing item | 爪击被接管，改用该道具自身的攻击 / The claw is taken over; that item's own attack is used |
| 持有十字准心（Marked） / Holding Marked | 爪击只朝准心标记攻击，准心出现前不攻击 / The claw only fires at the crosshair marker, and will not attack before it exists |
| 处于禁止攻击的无敌状态 / Cannot-attack invincibility | 爪击停止，海王星蓄力条保持不动 / The claw stops; the Neptunus charge bar is left untouched |

---

## 兼容性 / Compatibility

本 mod 的核心是**取代泪弹攻击**，因此所有以泪弹为前提的道具都需要单独处理。分为两类：

1. **改造型**——道具仍然有效，但效果被翻译到爪击上（伤害、体型、射速、命中特效等）。
2. **覆盖型**——道具直接取代爪击，恢复为原版行为。例如：胎儿博士、硫磺火、史诗胎儿博士、妈妈的菜刀、科技 X、英灵剑、剖腹产。

This mod is built around **replacing the tear attack**, so items that assume
tears need explicit handling. Two broad categories exist:

1. **Modified** — the item still works, but its effect is translated onto the
   claw (damage, size, fire rate, on-hit procs, and so on).
2. **Overriding** — the item replaces the claw outright and vanilla behaviour
   takes over. Examples: Dr. Fetus, Brimstone, Epic Fetus, Mom's Knife, Tech X,
   Spirit Sword, Caesarean Section.

由于 mod 添加的道具与角色 ID 由游戏在运行时分配，本 mod 通过**名称**解析自己添加的 ID，而不是写死数字。

Because item IDs for modded content are assigned at runtime, this mod resolves
its own collectible and character IDs by name rather than hard-coding them. It
does not assume a fixed ID for anything it adds.

---

## 从源码构建 / Building from Source

本仓库只跟踪 mod 本体（`mod/`）。静态检查工具刻意不入库，所以刚克隆下来时无法直接跑检查。

The repository tracks only the mod itself (`mod/`). The static-check tooling is
kept out of the repository on purpose, so a fresh clone cannot run the checks
until those tools are present.

安装开发版：把 `mod/` 的内容复制到 `mods/zekrom/`。没有编译步骤——`main.lua` 由 REPENTOGON 直接加载。

To install a development build, copy the contents of `mod/` into
`mods/zekrom/`. There is no compile step: `main.lua` is loaded directly by
REPENTOGON.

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

本仓库的源代码与原创美术以 **TODO: 待定** 发布。

The source code and original artwork in this repository are released under
**TODO: choose a license**.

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