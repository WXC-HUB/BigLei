# FEAT-002: buried-items

| 字段 | 值 |
|---|---|
| ID | FEAT-002 |
| 状态 | ✅ 完成 |
| 起 | 2026-08-14 |
| 止 | 2026-08-14 |
| 一句话目的 | 加入普通雷、探测器、无人机和防护服组成的埋藏物系统 |
| 需独立 UI 设计 | 是 |
| 归属模块 | Minefield |
| 关联模块 | EventBus |
| 新建模块 | EventBus（按顺序派发并等待结算事件完成） |

## 术语 (Terminology)

> 中英对照。start 初定 → discuss 确认 → spec 锁定 → that-is-all 归档。同步 [导航文档](../NAVIGATION.md) 术语库。

| 中文 | English | 定义 | 所属模块 | 状态 |
|---|---|---|---|---|
| 埋藏物 | Buried Item | 预先埋入格位、在翻出时立即产生效果的对象总称 | Minefield | ✅ 归档 |
| 普通雷 | Standard Mine | 翻出时扣除一条生命且参与邻雷数字计算的埋藏物 | Minefield | ✅ 归档 |
| 探测器 | Detector | 翻出时扫描周围3×3范围、翻开非雷格并标记普通雷的埋藏物 | Minefield | ✅ 归档 |
| 无人机 | Drone | 翻出时随机翻开一个尚未翻开的非普通雷格位的埋藏物 | Minefield | ✅ 归档 |
| 防护服 | Protective Suit | 翻出时增加一条生命的埋藏物 | Minefield | ✅ 归档 |
| 生命 | Life | 玩家承受普通雷伤害的剩余次数，归零时本局失败 | Minefield | ✅ 归档 |
| 结算事件 | Resolution Event | 描述一次翻格、扫描、飞行、爆炸或治疗步骤及其目标的数据 | EventBus | ✅ 归档 |
| 事件总线 | Event Bus | 排队派发结算事件并等待对应动效完成后再推进下一步的调度器 | EventBus | ✅ 归档 |

## Discuss

**Q1: 普通雷与原有失败规则如何衔接？**
A: 玩家初始3条生命；普通雷翻出时扣1条，只有生命归零才失败，已翻出的雷保持可见。

**Q2: 特殊埋藏物的数量与落点如何处理？**
A: 9×9局中保留10个普通雷，并放置探测器、无人机、防护服各2个；所有埋藏物避开首次翻开的3×3安全区，且不重复占格。

**Q3: 探测器和无人机是否触发连锁？**
A: 自动翻开的特殊埋藏物同样触发效果；探测器扫描到普通雷只插旗不引爆，无人机可清除目标上的错误旗帜后强制翻开。

**Q4: 胜利与数字如何计算？**
A: 只有普通雷参与邻雷数字；翻开全部非普通雷格位即胜利，普通雷无需全部翻出。

**Q5: 道具连锁与动效如何保证逐步结算？**
A: 新建 EventBus 模块；每次翻格及其派生效果拆成结算事件排队。事件先改变当前一步状态并播放对应3D动效，动效完成后才派发下一事件；队列期间锁定棋盘输入。

**Q6: 事件队列是否会破坏原本大片翻开的爽感？**
A: 不会。普通空白扩散合并为单个 `flood_batch` 事件，一次结算整片区域，并按距离错峰播放约0.1秒的单格翻开动效；特殊埋藏物从批量区域中分离，随后逐个清晰结算。

### ▶ 共识 (锁定后进 /wxc-mini:spec)

1. 本 feature 继续归属 Minefield，不新建或关联其他模块。
2. 每局初始3条生命，10个普通雷，探测器、无人机、防护服各2个，首次3×3区域不放埋藏物。
3. 普通雷扣1条生命，生命归零才失败；只有普通雷参与邻雷数字和剩余雷数。
4. 探测器翻开周围3×3非雷格并自动标记其中普通雷，无人机随机翻开一个未翻开的非普通雷格，防护服增加1条生命。
5. 自动翻开可触发埋藏物连锁，但同一格只能结算一次；翻开全部非普通雷格即胜利。
6. HUD 新增生命显示，方块以不同颜色与符号展示四类已翻出的埋藏物。
7. 新建 EventBus 模块逐步结算连锁；普通雷播放爆炸、探测器播放扫描波、无人机粒子飞向目标、防护服播放治疗粒子，动效完成后再进入下一事件。
8. 普通空白扩散保留大片翻开体验：同片区域作为一个批量事件结算，单格翻开约0.1秒并形成短促波次；埋藏物单独排队，不混在批量动画中同时触发。

## Wireframe

### BuriedItems 线框

- **产物 (FEAT 工作线框)**: [FEAT-002-BuriedItemsWireframe.html](wireframes/FEAT-002-BuriedItemsWireframe.html)
- **基线 (模块归档线框)**: `docs/modules/Minefield/GameWireframe.html`
- **归属模块**: Minefield（关联 EventBus）
- **本次改动 (vs 归档)**: 🆕 新增生命标签与埋藏物视觉状态；✏️ 改动方块翻出行为和状态提示
- **节点/受控字段**: 共11节点，受控7个（Button 1 / Label 4 / Node3D 2）
- **行为标签分布**: 赋值4 / 点击3 / 悬停1 / 状态2 / 拷贝1
- **用到的术语**: 埋藏物、普通雷、探测器、无人机、防护服、生命、格位、方块
- **接口对齐结论**: 扩展现有 `reveal_cell()` 和 `changed`；新增 EventBus 的 `enqueue()`、`complete_current()`、`queue_drained` 与动效事件；场景控制器消费事件并在动效结束后确认完成
- **待 XC 决策的开放问题**: 0项
- **归档处置建议 (供 that-is-all)**: 融合进 `docs/modules/Minefield/GameWireframe.html`

## Spec

### 验收标准

> 全部勾完才视为本 feature 完成。

- [ ] AC1 新局生成10个普通雷及探测器、无人机、防护服各2个，首次翻开3×3范围没有任何埋藏物。
- [ ] AC2 玩家初始3条生命，翻出普通雷扣1条且游戏继续，生命归零时才失败并锁定棋盘。
- [ ] AC3 翻出探测器会处理周围3×3：普通雷自动插旗，其他未翻开格自动翻开并正常触发埋藏物。
- [ ] AC4 翻出无人机会随机翻开一个尚未翻开的非普通雷格子，且不会选择已翻开格或普通雷。
- [ ] AC5 翻出防护服增加1条生命，同一埋藏物不会重复结算。
- [ ] AC6 HUD 实时显示生命；四类埋藏物翻出后拥有可区分的颜色/符号；剩余雷数只统计普通雷旗帜。
- [ ] AC7 翻开全部非普通雷格即胜利，埋藏物规则测试和Godot无头场景加载通过。
- [ ] AC8 连锁效果通过事件总线逐事件派发；结算期间锁定输入；普通雷、探测器、无人机、防护服均播放不同动效且动效完成后才推进队列。
- [ ] AC9 普通空白区域作为单个批量事件一次结算，格子以不超过0.1秒的单格翻转形成短促扩散波；埋藏物在批量事件之后独立结算。

### 涉及的代码改动 (预估)

| 文件 | 改动 | 所属模块 |
|---|---|---|
| `scripts/minefield_model.gd` | 扩展埋藏物类型、生命、生成、连锁效果与胜负规则 | Minefield |
| `scripts/minefield_event_bus.gd` | 新建结算事件队列、逐事件派发、完成确认与队列结束信号 | EventBus |
| `scripts/cell_view.gd` | 增加四类埋藏物的3D颜色与符号 | Minefield |
| `scripts/main.gd` | 增加生命HUD与埋藏物效果状态提示 | Minefield |
| `tests/test_minefield.gd` | 增加生命、探测器、无人机、防护服及生成约束测试 | Minefield |
| `tests/test_effects.gd` | 新建四类结算动效的无头生命周期测试 | Minefield, EventBus |
| `docs/features/wireframes/FEAT-002-BuriedItemsWireframe.html` | 记录HUD和方块交互变化 | Minefield |
| `docs/NAVIGATION.md` | 登记并锁定埋藏物术语 | — |

### 修改范围（合同）

> do-it 只能在“允许”内动手，verify/Plan-Check 拿“禁止”抓越界。要动“禁止”里的东西 → 停下扩 spec 或另开 FEAT。

- **允许修改**（精确到文件/目录，可含通配）：
  - `scripts/minefield_model.gd`、`scripts/minefield_event_bus.gd`、`scripts/cell_view.gd`、`scripts/main.gd`、`tests/test_minefield.gd`、`tests/test_effects.gd`、`docs/**`
- **禁止修改**（本 FT 明确不许碰的稳定区/他人地盘）：
  - `project.godot`、`scenes/**`、`.git/**`

### 数据 schema 变更

无持久化 schema。局内格位字典新增 `buried_type`，模型新增 `lives`、特殊埋藏物数量与最近效果文本；均随新局重置。

### 边界 & 不做

- ❌ 不增加埋藏物选择界面、局外升级、存档、动画或音效。
- ❌ 不改变棋盘尺寸、普通雷数量、鼠标操作或侧45°相机。

### 风险 / 已知坑

- ⚠️ 多个特殊埋藏物可能连锁触发，必须先标记已翻开再结算，避免递归重复。
- ⚠️ 探测器自动插旗与无人机清除错误旗帜都必须同步 `flags_placed`，否则剩余雷数会漂移。
- ⚠️ 生成候选必须同时容纳16个埋藏物并排除首次3×3安全区。
- ⚠️ 事件处理器必须对无效/已翻开目标幂等，队列排空时才能判定最终胜负并解锁输入。
- ⚠️ 无头运行没有可见画面，动效验证需同时检查事件开始/完成顺序与场景节点生命周期。
- ⚠️ 大片空白不能按格位逐个占用事件队列，否则会把经典扫雷的瞬时扩散拖成漫长动画。

## Implementation Log

### 2026-08-14 实施记录

**改动摘要**: 在原有扫雷模型中加入四类埋藏物与生命系统；新建 EventBus 模块，把翻格、爆炸、扫描、飞行、治疗和批量扩散拆成可等待的结算事件；加入对应3D程序化动效与输入锁。

**实际改的文件** (与 spec 对照):
- ✅ `scripts/minefield_model.gd` — 埋藏物生成、生命、连锁效果、批量扩散与事件队列接入。
- ✅ `scripts/minefield_event_bus.gd` — 顺序派发、动效完成确认、清空/重置和队列结束信号。
- ✅ `scripts/cell_view.gd` — 四类视觉、0.1秒翻格和标旗弹性动效。
- ✅ `scripts/main.gd` — 生命HUD、事件消费、输入锁、爆炸/扫描波/无人机光点/治疗粒子及批量翻开波次。
- ✅ `tests/test_minefield.gd` — 规则、事件顺序、分步扣命和单批次扩散共13组测试。
- ✅ `tests/test_effects.gd` — 四类专属动效、批量波次和事件总线集成生命周期测试。
- ✅ `docs/features/wireframes/FEAT-002-BuriedItemsWireframe.html` — EventBus、EffectsRoot、生命HUD与行为说明。
- ✅ `docs/NAVIGATION.md` — EventBus 模块和8条新术语登记。

**模块增减兑现**:
- 🟢 新建 EventBus — 落到 `scripts/minefield_event_bus.gd`，由 Minefield 模型生产事件、主场景消费事件。

**验收勾选**:
- [x] AC1 四类埋藏物数量与首次3×3安全区。
- [x] AC2 普通雷逐条扣命，生命归零失败。
- [x] AC3 探测器3×3翻开与普通雷标记。
- [x] AC4 无人机只选未翻开的非普通雷目标。
- [x] AC5 防护服加命且只结算一次。
- [x] AC6 生命HUD、四类视觉和普通雷剩余计数。
- [x] AC7 全部非普通雷格翻开后胜利，规则与场景测试通过。
- [x] AC8 EventBus 逐步结算、输入锁及四类专属动效。
- [x] AC9 普通空白区单批次结算，以0.1秒单格动效形成短促扩散波。

**验证方式**: Godot 4.6.2 editor 编译、13/13规则测试、6/6动效生命周期测试、主场景无头运行。
**踩坑 / 后续 TODO**: Godot严格类型检查要求批量波次距离显式声明为 `int`；已修复并重跑编辑器校验。

## 受影响文件

| 文件 | 类型 | 所属模块 |
|---|---|---|
| `scripts/minefield_model.gd` | 修改 | Minefield, EventBus |
| `scripts/minefield_event_bus.gd` | 新建 | EventBus |
| `scripts/cell_view.gd` | 修改 | Minefield |
| `scripts/main.gd` | 修改 | Minefield, EventBus |
| `tests/test_minefield.gd` | 修改 | Minefield, EventBus |
| `tests/test_effects.gd` | 新建 | Minefield, EventBus |
| `docs/features/wireframes/FEAT-002-BuriedItemsWireframe.html` | 新建 | Minefield, EventBus |
| `docs/modules/Minefield/GameWireframe.html` | 修改 | Minefield |
| `docs/NAVIGATION.md` | 修改 | — |

## 验收报告 (Verify)

> 由 `/wxc-mini:verify FEAT-002` 生成。Goal-Backward 证据 + 多维 review。日期 2026-08-14。

### 验收标准逐条

| AC | 结果 | 证据 (文件:行 / 场景路径 / 自测) |
|---|---|---|
| AC1 数量与首次安全区 | ✅ PASS | `scripts/minefield_model.gd` 的 `_place_buried_items()` 无重复放置16个埋藏物；`tests/test_minefield.gd:88-98` 验证10/2/2/2与3×3空区。 |
| AC2 生命与普通雷 | ✅ PASS | `scripts/minefield_model.gd:160-167` 分步扣命；`tests/test_minefield.gd` 验证前三次踩雷状态。 |
| AC3 探测器 | ✅ PASS | `scripts/minefield_model.gd:169-184` 将3×3普通雷排入 mark、其他格排入 flip；对应探测器测试通过。 |
| AC4 无人机 | ✅ PASS | `scripts/minefield_model.gd:186-202` 候选排除已翻开格和普通雷；无人机测试通过。 |
| AC5 防护服 | ✅ PASS | `scripts/minefield_model.gd:204-207` 加命；测试确认重复翻格不重复结算。 |
| AC6 HUD与视觉 | ✅ PASS | `scripts/main.gd:278` 创建 LivesLabel；`scripts/cell_view.gd:59-78` 提供四类独立颜色/符号。 |
| AC7 胜利和基础运行 | ✅ PASS | 队列排空后统一判断安全格完成；规则测试13/13、编辑器和主场景无头加载退出码0。 |
| AC8 逐步结算与专属动效 | ✅ PASS | `scripts/minefield_event_bus.gd:13-48` 等待 `complete_current()`；`scripts/main.gd:133-235` 逐事件等待五类动效；集成测试验证翻格后下一事件才扣命。 |
| AC9 批量翻开体验 | ✅ PASS | `scripts/minefield_model.gd:208-248` 聚合 `flood_batch`；`scripts/main.gd:162-172` 单格0.1秒、距离错峰且整批只等待一次；测试确认空白区仅产生一个批量事件。 |

### 接口 / 结构 / 术语一致性

- 对外接口: EventBus 的 `enqueue()`、`complete_current()`、`reset()`、`is_busy()`、`event_started`、`event_completed`、`queue_drained` 均存在并有调用证据。
- 线框漂移: 无；归档线框含 `MinefieldEventBus`、`EffectsRoot`、`LivesLabel` 与批量波次说明，和运行时创建结构一致。
- 术语: 埋藏物、普通雷、探测器、无人机、防护服、生命、结算事件、事件总线均已登记。

### 多维 review

| 维度 | 状态 | 发现 |
|---|---|---|
| 正确性 | ✅ PASS | 同格先标记已翻开再排效果，避免连锁重复；胜负延后到队列排空判定。 |
| 边界 | ✅ PASS | 队列忙时拒绝玩家输入；失败清除待处理事件；无人机不会选择普通雷。 |
| 一致性 | ✅ PASS | 普通扩散用批量事件，埋藏物用独立事件，兼顾原扫雷节奏与效果可读性。 |
| 范围越界 | ✅ PASS | 所有代码和文档改动均在扩展后的 Spec 允许范围内。 |
| 回归 | ✅ PASS | 首次安全、插旗、数字、胜负、重开和悬停回归测试继续通过。 |

### 结论

- 通过: 9/9 AC；FAIL 0条、WARN 0条。
- 判定: **可收尾**。

## 结案总结 (Wrap-up)

### 技术结论

- 埋藏物作为格位的 `BuriedType` 存储，只有普通雷参与邻雷数字；特殊埋藏物占安全格并在翻出后触发效果。
- EventBus 以“解析当前一步 → 派发动效 → 等待完成确认 → 下一事件”的顺序处理连锁，结算期间锁定棋盘输入。
- 普通空白扩散不逐格占用队列，而合并成 `flood_batch`；格子以0.1秒短动画错峰播放，保留大片翻开的即时反馈。
- 普通雷、探测器、无人机、防护服分别使用爆炸散射、扫描波、目标飞行光点、上升治疗粒子，均由程序化3D几何生成，无外部资源依赖。

### 对外接口 (供其他模块/FEAT 依赖)

| 接口 | 所属模块 | 签名 / 形态 | 说明 |
|---|---|---|---|
| `MinefieldEventBus.enqueue()` | EventBus | `enqueue(kind, payload, resolver)` | 将结算步骤加入队列，空闲时立即派发。 |
| `MinefieldEventBus.complete_current()` | EventBus | `void complete_current()` | 动效完成后确认当前事件并推进下一步。 |
| `MinefieldEventBus.reset()` | EventBus | `void reset()` | 重开时清空当前及待处理事件。 |
| signal `event_started` | EventBus | `event_started(event)` | 通知场景播放当前结算事件的动效。 |
| signal `event_completed` | EventBus | `event_completed(event)` | 当前事件收到完成确认后发出。 |
| signal `queue_drained` | EventBus | `queue_drained` | 全部结算完成，供模型判断胜负和场景解锁。 |
| `MinefieldModel.set_event_bus()` | Minefield | `set_event_bus(bus)` | 将模型产生的结算步骤路由到指定事件总线。 |

### 遗留 & 后续

- 当前动效采用程序化几何，后续美术 Feature 可替换为正式粒子、音效、镜头震动与道具模型而不改变事件协议。
- 可在实际窗口体验后微调四类动效时长，但普通空白翻格的单格时长应继续保持约0.1秒。
