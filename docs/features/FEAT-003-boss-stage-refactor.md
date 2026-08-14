# FEAT-003: boss-stage-refactor

| 字段 | 值 |
|---|---|
| ID | FEAT-003 |
| 状态 | ✅ 完成 |
| 起 | 2026-08-14 |
| 止 | 2026-08-14 |
| 一句话目的 | 参考概念图重构为竖屏挖掘道具攻击Boss的舞台场景 |
| 需独立 UI 设计 | 是 |
| 归属模块 | BossBattle |
| 关联模块 | Minefield, EventBus |
| 新建模块 | BossBattle（管理Boss血量、挖掘资源、武器伤害和战斗HUD） |

## 术语 (Terminology)

| 中文 | English | 定义 | 所属模块 | 状态 |
|---|---|---|---|---|
| Boss战 | Boss Battle | 通过挖掘埋藏武器并制造连锁来削减Boss血量的单局战斗 | BossBattle | ✅ 归档 |
| 挖掘次数 | Dig Charge | 玩家可主动选择覆盖格并启动一次3×3翻开波次的剩余次数 | BossBattle | ✅ 归档 |
| 攻击道具 | Attack Item | 翻出后自动飞向Boss并造成伤害的火箭、炸弹、钻头或炸药桶 | BossBattle | ✅ 归档 |
| 补给 | Supply | 翻出后返还一次挖掘次数的辅助埋藏物 | BossBattle | ✅ 归档 |

## Discuss

**Q1: 从扫雷到找道具后保留什么？**
A: 保留覆盖格、大片翻开、埋藏物连锁和事件动效；移除普通雷、旗帜、邻雷数字、剩余雷数与踩雷生命。

**Q2: 没有错误格时如何形成目标？**
A: 每局给8次主动挖掘，每次翻开目标周围3×3；攻击道具削减Boss血量，辅助道具扩大探索或返还一次挖掘。

**Q3: 参考图的视觉结构如何落地？**
A: 900×1200竖屏；顶部原创手绘Boss舞台和血条，中部侧45°3D棋盘，底部道具发现栏与挖掘按钮提示。

### ▶ 共识 (锁定后进 /wxc-mini:spec)

1. 新建 BossBattle 模块，关联 Minefield 与 EventBus。
2. 删除普通雷、插旗、邻雷数字、剩余雷数和生命UI，不保留扫雷失败逻辑。
3. 玩家初始8次挖掘，每次点击覆盖格翻开3×3，单格0.1秒错峰形成短促波次。
4. 埋藏探测器2、无人机2、补给1、火箭2、炸弹2、钻头1、炸药桶1；攻击道具自动伤害Boss。
5. Boss初始5000 HP；火箭600、炸弹450、钻头800、炸药桶1000伤害；HP归零胜利，挖掘次数耗尽且事件结算完成后失败。
6. 场景采用原创Boss舞台背景、顶部Boss HUD、中部3D棋盘和底部道具栏。

## Wireframe

### BossBattle 线框

- **产物 (FEAT 工作线框)**: [FEAT-003-BossBattleWireframe.html](wireframes/FEAT-003-BossBattleWireframe.html)
- **基线 (模块归档线框)**: `docs/modules/Minefield/GameWireframe.html`
- **归属模块**: BossBattle
- **本次改动 (vs 归档)**: 竖屏整体重排；新增Boss背景/血条和道具栏；移除旗帜、数字、雷数、生命
- **节点/受控字段**: BossBackdrop、BossHealthBar、BossHealthLabel、Board、DigLabel、ItemTray、StatusLabel
- **行为标签分布**: 赋值6 / 点击1 / 状态3 / 拷贝2
- **用到的术语**: Boss战、挖掘次数、攻击道具、埋藏物、事件总线
- **接口对齐结论**: 重构 `MinefieldModel` 局内状态；新增Boss伤害与道具发现信号，继续复用EventBus逐步结算
- **待 XC 决策的开放问题**: 0项
- **归档处置建议 (供 that-is-all)**: 覆盖 `docs/modules/BossBattle/BossBattleWireframe.html`

## Spec

### 验收标准

- [ ] AC1 项目以900×1200竖屏运行，原创Boss舞台背景占据上半屏，3D棋盘和底部道具栏层级清楚。
- [ ] AC2 棋盘不生成普通雷，不显示旗帜、邻雷数字、剩余雷数或生命。
- [ ] AC3 点击覆盖格消耗一次挖掘并批量翻开周围3×3，单格动效约0.1秒。
- [ ] AC4 探测器、无人机和补给分别扩大翻开、随机翻格、增加一次挖掘。
- [ ] AC5 火箭、炸弹、钻头、炸药桶翻出后播放不同攻击动效并扣减对应Boss HP。
- [ ] AC6 顶部Boss血条和数值实时更新，底部道具栏累计展示已发现道具数量。
- [ ] AC7 Boss HP归零胜利；挖掘次数为0且事件队列排空后失败；结算期间锁定输入。
- [ ] AC8 规则测试、事件顺序测试、动效生命周期测试和Godot编辑器/主场景无头加载通过。

### 涉及的代码改动 (预估)

| 文件 | 改动 | 所属模块 |
|---|---|---|
| `assets/art/boss_stage.png` | 新建原创Boss舞台背景 | BossBattle |
| `project.godot` | 改为900×1200竖屏 | BossBattle |
| `scripts/minefield_model.gd` | 重构为挖掘次数、7类道具、Boss HP与胜负 | BossBattle, Minefield |
| `scripts/cell_view.gd` | 移除雷/数字/旗帜视觉，增加攻击道具符号与颜色 | Minefield |
| `scripts/main.gd` | 重构背景、Boss HUD、棋盘布局、道具栏和攻击动效 | BossBattle |
| `tests/test_minefield.gd` | 重写找道具/Boss战规则测试 | BossBattle, Minefield |
| `tests/test_effects.gd` | 扩展攻击动效与场景结构测试 | BossBattle, EventBus |
| `docs/NAVIGATION.md` | 新建BossBattle模块并归档术语 | — |

### 修改范围（合同）

- **允许修改**：`assets/**`、`project.godot`、`scripts/**`、`tests/**`、`docs/**`
- **禁止修改**：`.git/**`、工作区外文件

### 数据 schema 变更

无持久化；局内模型移除雷/旗帜/生命，新增 `boss_hp`、`digs_remaining`、`found_items` 与7类道具。

### 边界 & 不做

- ❌ 不实现旗帜、普通雷、邻雷数字、生命或传统扫雷胜负。
- ❌ 不实现Boss主动攻击、局外升级、关卡选择、存档或音效。

### 风险 / 已知坑

- ⚠️ 竖屏下3D棋盘必须避开Boss HUD和底部道具栏。
- ⚠️ 没有普通雷后不能复用零邻雷泛洪，否则第一次点击会翻完整张棋盘。
- ⚠️ 生成图仅作背景，文字、血条、棋盘和道具必须保持引擎原生可读性。

## Implementation Log

### 2026-08-14 实施记录

**改动摘要**: 将横屏3D扫雷重构为900×1200竖屏Boss战；加入原创Boss舞台背景、Boss HP、8次挖掘、3×3批量翻开、七类埋藏道具、底部发现栏和四类武器攻击动效，并移除普通雷/旗帜/数字/生命。

**实际改的文件** (与 spec 对照):
- ✅ `assets/art/boss_stage.png` — 使用内置 imagegen 按参考构图生成原创手绘Boss舞台背景。
- ✅ `project.godot` — 改为900×1200竖屏逻辑分辨率。
- ✅ `scripts/minefield_model.gd` — 重构为挖掘次数、道具分布、Boss HP和新胜负条件。
- ✅ `scripts/cell_view.gd` — 删除雷/旗/数字视觉，增加七类道具颜色与符号。
- ✅ `scripts/main.gd` — 新建Boss HUD、背景、透视棋盘布局、道具栏及武器命中动效。
- ✅ `tests/test_minefield.gd` — 重写10组找道具/Boss战规则测试。
- ✅ `tests/test_effects.gd` — 覆盖3×3波次、辅助道具和四类攻击动效生命周期。
- ✅ `docs/features/wireframes/FEAT-003-BossBattleWireframe.html` — 记录竖屏新结构。

**模块增减兑现**:
- 🟢 新建 BossBattle — 落到模型Boss状态、主场景战斗HUD、原创背景及模块归档线框。

**验收勾选**:
- [x] AC1 竖屏Boss舞台、3D棋盘、底部道具栏层级清楚。
- [x] AC2 普通雷、旗帜、数字、雷数与生命已移除。
- [x] AC3 点击消耗一铲并以0.1秒波次翻开3×3。
- [x] AC4 探测器、无人机、补给效果完整。
- [x] AC5 四类武器拥有独立飞行/命中颜色并按配置伤害Boss。
- [x] AC6 Boss HUD与七类道具计数实时更新。
- [x] AC7 Boss归零胜利、铲子耗尽失败、结算期间输入锁定。
- [x] AC8 规则、动效、编辑器、场景加载与实机截帧验证通过。

**验证方式**: Godot 4.6.2 editor 编译；规则10/10；动效8/8；主场景无头加载；675×900运行窗口截帧检查首帧及道具结算后画面。
**踩坑 / 后续 TODO**: 初版相机遮挡Boss，已降低俯角、缩小棋盘并下移；最终截图确认Boss、棋盘、状态栏和道具栏互不遮挡。

## 受影响文件

| 文件 | 类型 | 所属模块 |
|---|---|---|
| `assets/art/boss_stage.png` | 新建 | BossBattle |
| `project.godot` | 修改 | BossBattle |
| `scripts/minefield_model.gd` | 重构 | BossBattle, Minefield |
| `scripts/cell_view.gd` | 重构 | Minefield |
| `scripts/main.gd` | 重构 | BossBattle, Minefield, EventBus |
| `tests/test_minefield.gd` | 重构 | BossBattle, Minefield |
| `tests/test_effects.gd` | 修改 | BossBattle, EventBus |
| `docs/features/wireframes/FEAT-003-BossBattleWireframe.html` | 新建 | BossBattle |
| `docs/modules/BossBattle/BossBattleWireframe.html` | 新建 | BossBattle |
| `docs/NAVIGATION.md` | 修改 | — |

## 验收报告 (Verify)

> 由 `/wxc-mini:verify FEAT-003` 生成。Goal-Backward 证据 + 多维 review。日期 2026-08-14。

### 验收标准逐条

| AC | 结果 | 证据 |
|---|---|---|
| AC1 竖屏视觉结构 | ✅ PASS | `project.godot` 为900×1200；运行截图显示顶部Boss/血条、中部棋盘、底部资源栏分层完整。 |
| AC2 移除扫雷负担 | ✅ PASS | 格位schema仅含 `buried_type/revealed`；CellView只接受左键；规则测试确认无mine/flagged/adjacent字段。 |
| AC3 挖掘波次 | ✅ PASS | `MinefieldModel.reveal_cell()`扣除Dig Charge并排入半径1批次；`Main._play_batch()`以0.1秒单格动效播放。 |
| AC4 辅助道具 | ✅ PASS | 探测器排入周边批次，无人机选择随机覆盖格，补给返还一次挖掘；对应测试通过。 |
| AC5 攻击道具 | ✅ PASS | 火箭600、炸弹450、钻头800、炸药桶1000；四类事件均飞向Boss并播放命中散射。 |
| AC6 HUD同步 | ✅ PASS | `BossHealthBar/Label`、`DigsLabel`、七类ItemTray标签由 `_refresh_board()`统一刷新；结算后截图显示5000→4400和火箭×1。 |
| AC7 胜负与输入锁 | ✅ PASS | 队列排空后按Boss HP/挖掘次数判断；事件忙时拒绝点击；规则测试覆盖胜负。 |
| AC8 综合验证 | ✅ PASS | 规则10/10、动效8/8、编辑器编译、无头场景、运行截帧均通过。 |

### 接口 / 结构 / 术语一致性

- 对外接口: `reveal_cell(coord)`、`found_count(type)`、Boss HP/Dig Charge状态与EventBus事件均存在。
- 线框漂移: 无；BossBattle归档线框与运行时背景、HUD、棋盘、EventBus、EffectsRoot及ItemTray一致。
- 术语: Boss战、挖掘次数、攻击道具、补给均已归档。

### 多维 review

| 维度 | 状态 | 发现 |
|---|---|---|
| 正确性 | ✅ PASS | 道具无重复占格，攻击伤害和资源结算闭合。 |
| 边界 | ✅ PASS | 已揭开格、无挖掘次数、结束态和忙队列均拒绝新输入。 |
| 一致性 | ✅ PASS | 玩法目标、Boss反馈和竖屏构图围绕“挖道具打Boss”统一。 |
| 范围越界 | ✅ PASS | 改动均在Spec允许范围内。 |
| 回归 | ✅ PASS | EventBus顺序与0.1秒批量翻开保留；传统扫雷行为按明确需求移除。 |

### 结论

- 通过: 8/8 AC；FAIL 0条、WARN 0条。
- 判定: **可收尾**。

## 结案总结 (Wrap-up)

### 技术结论

- 游戏主循环正式从扫雷改为“有限挖掘 → 发现道具 → 逐步结算 → 攻击Boss”。
- 棋盘不再表达危险推理，而是承担隐藏奖励、3×3翻开波次和道具连锁的舞台职责。
- 生成背景只承载Boss与剧场氛围；血条、棋盘、文字和道具栏全部由Godot原生节点渲染，保证动态与可读性。
- EventBus协议继续作为动效和数值结算的边界，方便后续替换正式道具模型、粒子和音效。

### 对外接口 (供其他模块/FEAT 依赖)

| 接口 | 所属模块 | 签名 / 形态 | 说明 |
|---|---|---|---|
| `reveal_cell()` | BossBattle | `bool reveal_cell(coord)` | 消耗一次挖掘并排入3×3翻开批次。 |
| `found_count()` | BossBattle | `int found_count(type)` | 返回本局已发现的指定道具数量。 |
| `boss_hp` | BossBattle | `int` | 当前Boss生命，范围0…5000。 |
| `digs_remaining` | BossBattle | `int` | 当前可主动挖掘次数。 |
| `game_finished` | BossBattle | `game_finished(won)` | Boss归零或铲子耗尽后发出。 |

### 遗留 & 后续

- 目前攻击物为程序化光球，后续可制作火箭、炸弹、钻头、炸药桶正式3D模型与音效。
- 当前Boss不主动攻击；若加入回合压力，应另开Feature，不重新引入普通雷或插旗。
