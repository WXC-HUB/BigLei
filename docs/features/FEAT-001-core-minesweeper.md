# FEAT-001: core-minesweeper

| 字段 | 值 |
|---|---|
| ID | FEAT-001 |
| 状态 | ✅ 完成 |
| 起 | 2026-08-14 |
| 止 | 2026-08-14 |
| 一句话目的 | 实现侧45°视角的3D扫雷核心玩法 |
| 需独立 UI 设计 | 是 |
| 归属模块 | Minefield |
| 关联模块 | — |
| 新建模块 | Minefield |

## 术语 (Terminology)

> 中英对照。start 初定 → discuss 确认 → spec 锁定 → that-is-all 归档。同步 [导航文档](../NAVIGATION.md) 术语库。

| 中文 | English | 定义 | 所属模块 | 状态 |
|---|---|---|---|---|
| 雷区 | Minefield | 承载扫雷规则、格位状态与3D表现的完整游戏区域 | Minefield | ✅ 归档 |
| 格位 | Cell | 雷区中具有坐标、数字及揭开或标记状态的最小逻辑单位 | Minefield | ✅ 归档 |
| 方块 | Tile | 与格位对应、供玩家交互并呈现状态变化的3D实体 | Minefield | ✅ 归档 |
| 侧45°视角 | Three-quarter View | 从斜上方观察平面雷区与3D方块的固定游戏视角 | Minefield | ✅ 归档 |

## Discuss

> 由 `/wxc-mini:discuss FEAT-XXX` 填充。设计共识与决策清单 (3-7 条)。

**Q1: 第一版的棋盘规模与核心操作如何定义？**
A: 固定 9×9、10 雷；左键揭开，右键插旗，重开按钮开始新局。
理由 / 备注: 优先交付规则完整、可快速验证的经典初级局。

**Q2: 首次点击与连续揭开如何处理？**
A: 首次揭开格位及其邻居不生成雷；数字为 0 时自动扩散相邻安全格位。
理由 / 备注: 避免开局即失败，并保留经典扫雷节奏。

**Q3: 3D 表现与镜头如何处理？**
A: 逻辑仍是平面正方形网格；每个格位由可点击的 3D 方块表现，固定正交相机从斜上方约 45°观察。
理由 / 备注: 逻辑与表现解耦，既清晰又符合项目视觉方向。

**Q4: 第一版的完成边界是什么？**
A: 包含计时、剩余雷数、胜负反馈和重开；不包含难度选择、存档、音效、角色包装及移动端长按。

### ▶ 共识 (锁定后进 /wxc-mini:spec)

1. 本 feature 归属并新建 Minefield 模块，不关联其他模块。
2. 第一版固定 9×9、10 雷，提供揭开、插旗、数字提示、空白扩散、胜负与重开完整循环。
3. 首次揭开格位及其八邻域安全，雷在首次操作时延迟生成。
4. 逻辑采用二维格位数据，表现采用平面雷区上的独立3D方块，固定正交侧45°视角。
5. HUD 显示剩余雷数、用时、游戏状态和重开按钮，并支持鼠标左右键操作。
6. 第一版不做难度选择、持久化、音效、角色包装及移动端专用交互。

### ▶ 实施期补充 (2026-08-14)

- Godot 首次导入会生成 `.godot/` 缓存目录，因此新增仓库级 `.gitignore` 仅忽略该可再生缓存，不改变游戏功能范围。

## Wireframe

> 仅“需独立 UI 设计 = 是”时，由 `/wxc-mini:wireframe FEAT-XXX` 填充（线框产物路径 + 结构结论）。否则本段写 “本 feature 无需独立 UI 设计”。

### Game 线框

- **产物 (FEAT 工作线框)**: [FEAT-001-GameWireframe.html](wireframes/FEAT-001-GameWireframe.html)
- **基线 (模块归档线框)**: 无 — 全新界面
- **归属模块**: Minefield
- **本次改动 (vs 归档)**: 全新游戏界面
- **节点/受控字段**: 共 10 节点，受控 6 个（Button 1 / Label 3 / Node3D 2）
- **行为标签分布**: 赋值 3 / 点击 3 / 悬停 0 / 状态 1 / 拷贝 1
- **用到的术语**: 雷区、格位、方块、侧45°视角
- **接口对齐结论**: ⚠️ 新项目需新增 `Minefield.start_new_game()`、`Minefield.reveal_cell()`、`Minefield.toggle_flag()` 与状态信号
- **待 XC 决策的开放问题**: 0 项
- **归档处置建议 (供 that-is-all)**: 覆盖 `docs/modules/Minefield/GameWireframe.html`

## Spec

> 由 `/wxc-mini:spec FEAT-XXX` 填充。验收标准、影响文件、数据 schema、边界 & 不做、风险。

### 验收标准

> 全部勾完才视为本 feature 完成。

- [ ] AC1 启动项目后出现 9×9 的可交互3D方块雷区，镜头以固定侧45°视角完整展示棋盘。
- [ ] AC2 首次左键揭开不会触雷，之后能正确显示相邻雷数，空白格会连续扩散。
- [ ] AC3 右键可插旗或取消插旗，已插旗格不会被左键揭开，HUD 剩余雷数同步变化。
- [ ] AC4 揭开雷后显示失败并揭示全部雷；揭开所有安全格后显示胜利，结束后禁止继续改动棋盘。
- [ ] AC5 重开按钮能恢复计时、状态、旗帜和棋盘，开始一局新的随机布局。
- [ ] AC6 规则自动测试通过，Godot 无头加载项目和主场景时无脚本错误。

### 涉及的代码改动 (预估)

| 文件 | 改动 | 所属模块 |
|---|---|---|
| `project.godot` | 新建 Godot 4 工程配置并指定主场景 | Minefield |
| `.gitignore` | 新建 Godot 导入缓存忽略规则 | — |
| `scenes/Main.tscn` | 新建主场景、3D世界、侧45°相机与HUD | Minefield |
| `scripts/minefield_model.gd` | 新建格位数据、延迟布雷、揭开扩散、插旗与胜负规则 | Minefield |
| `scripts/cell_view.gd` | 新建可拾取3D方块及状态视觉 | Minefield |
| `scripts/main.gd` | 新建场景控制器、棋盘生成、输入桥接、HUD与重开 | Minefield |
| `tests/test_minefield.gd` | 新建核心规则无头自动测试 | Minefield |
| `docs/NAVIGATION.md` | 锁定术语并登记 Minefield 落地状态 | — |

### 修改范围（合同）

> do-it 只能在“允许”内动手，verify/Plan-Check 拿“禁止”抓越界。要动“禁止”里的东西 → 停下扩 spec 或另开 FEAT。

- **允许修改**（精确到文件/目录，可含通配）：
  - `.gitignore`、`project.godot`、`scenes/**`、`scripts/**`、`tests/**`、`docs/**`
- **禁止修改**（本 FT 明确不许碰的稳定区/他人地盘）：
  - `.git/**` 与仓库级 Git 配置
  - 工作区外的 Godot 编辑器配置和用户文件

### 数据 schema 变更

无。本版没有存档或持久状态，局内数据仅存在于 Minefield 场景生命周期内。

### 边界 & 不做

- ❌ 不做难度选择、存档、排行榜、音效、角色演出或移动端长按操作。
- ❌ 不引入外部美术资源；第一版使用引擎基础几何体与程序化材质。

### 风险 / 已知坑

- ⚠️ 斜视角下必须给每个方块独立碰撞体，避免鼠标点击映射到错误格位。
- ⚠️ 首次安全区会排除最多9格，布雷算法必须从剩余候选格中无重复抽取。
- ⚠️ 3D文本在远距离可能不清晰，需用高对比颜色和合适正交尺寸保证可读性。

## Implementation Log

> 由 `/wxc-mini:do-it FEAT-XXX` 填充, 可多条按时间追加。

### 2026-08-14 实施记录

**改动摘要**: 新建 Godot 4 项目，实现独立扫雷规则模型、81个可拾取3D方块、固定侧45°相机、HUD、鼠标交互、胜负与重开，并加入无头规则测试。

**实际改的文件** (与 spec 对照):
- ✅ `.gitignore` — 忽略 Godot 可再生导入缓存。
- ✅ `project.godot` — 配置项目、窗口、渲染器、输入与主场景。
- ✅ `scenes/Main.tscn` — 提供游戏入口场景。
- ✅ `scripts/minefield_model.gd` — 实现延迟布雷、首次安全、数字、扩散、插旗、胜负和重置。
- ✅ `scripts/cell_view.gd` — 实现可拾取3D方块、数字/旗帜/雷状态及左右键输入。
- ✅ `scripts/main.gd` — 构建3D雷区、正交相机、HUD并桥接模型与表现。
- ✅ `tests/test_minefield.gd` — 覆盖首次安全、旗帜、雷数/数字、失败锁定和重置。

**模块增减兑现**:
- 🟢 新建 Minefield — 落到 `scripts/minefield_model.gd`、`scripts/cell_view.gd`、`scripts/main.gd` 与 `scenes/Main.tscn`。

**验收勾选**:
- [x] AC1 9×9可交互3D方块与固定正交侧45°视角。
- [x] AC2 首次安全、数字计算与空白扩散。
- [x] AC3 右键旗帜、揭开保护与剩余雷数同步。
- [x] AC4 胜负判定、揭雷与结束锁定。
- [x] AC5 重开完整重置局内状态。
- [x] AC6 规则测试5/5通过，项目与主场景无头加载无脚本错误。

**验证方式**: `godot --headless --editor --quit`、`godot --headless --script res://tests/test_minefield.gd`、`godot --headless --quit-after 5`。
**踩坑 / 后续 TODO**: Godot 4.6 将 Variant 类型推断警告视为错误，已为扩散队列元素增加显式 `Vector2i` 类型。

## 受影响文件

> 由 `/wxc-mini:do-it` 完成时填。

| 文件 | 类型 | 所属模块 |
|---|---|---|
| `.gitignore` | 新建 | — |
| `project.godot` | 新建 | Minefield |
| `scenes/Main.tscn` | 新建 | Minefield |
| `scripts/minefield_model.gd` | 新建 | Minefield |
| `scripts/cell_view.gd` | 新建 | Minefield |
| `scripts/main.gd` | 新建 | Minefield |
| `tests/test_minefield.gd` | 新建 | Minefield |
| `docs/features/wireframes/FEAT-001-GameWireframe.html` | 新建 | Minefield |
| `docs/NAVIGATION.md` | 修改 | — |

## 验收报告 (Verify)

> 由 `/wxc-mini:verify FEAT-XXX` 填（Goal-Backward 证据 + 多维 review）。非必跑；规模大/风险高建议必跑，纯占位类可注明免验收。

> 由 `/wxc-mini:verify FEAT-001` 生成。Goal-Backward 证据 + 多维 review。日期 2026-08-14。

### 验收标准逐条

| AC | 结果 | 证据 (文件:行 / 场景路径 / 自测) |
|---|---|---|
| AC1 9×9可交互3D雷区与侧45°视角 | ✅ PASS | `scripts/main.gd:3-4,39-48` 生成81个方块；`scripts/main.gd:97-100` 配置正交斜上相机；主场景无头运行通过。 |
| AC2 首次安全、数字与空白扩散 | ✅ PASS | `scripts/minefield_model.gd:53-76,90-126,128-144`；`tests/test_minefield.gd:17-22,32-43`。 |
| AC3 插旗保护与剩余雷数 | ✅ PASS | `scripts/minefield_model.gd:50-51,79-89`、`scripts/main.gd:60-68`；`tests/test_minefield.gd:24-30`。 |
| AC4 胜负、揭雷与结束锁定 | ✅ PASS | `scripts/minefield_model.gd:54,63-75,80,146-149`；`tests/test_minefield.gd:45-55`。 |
| AC5 重开完整重置 | ✅ PASS | `scripts/main.gd:28-51`、`scripts/minefield_model.gd:28-36`；`tests/test_minefield.gd:57-65`。 |
| AC6 自动测试与无头加载 | ✅ PASS | `tests/test_minefield.gd:6-12` 输出 `PASS: MinefieldModel 5/5`；Godot 4.6.2 editor、主场景无头命令均退出码0。 |

### 接口 / 结构 / 术语一致性

- 对外接口: `start_new_game()`、`reveal_cell()`、`toggle_flag()` 与模型信号均核实存在。
- 线框漂移: 无；线框节点与运行时生成的 `GameCamera`、`MinefieldRoot`、`CellView`、HUD 标签及按钮一致。
- 术语: 雷区、格位、方块、侧45°视角均与 NAVIGATION 锁定名一致。

### 多维 review

| 维度 | 状态 | 发现 |
|---|---|---|
| 正确性 | ✅ PASS | 延迟布雷、无重复抽样、邻雷计算、扩散、旗帜及胜负调用链闭合。 |
| 边界 | ✅ PASS | 无效坐标、已揭开、已插旗和游戏结束状态均拒绝后续非法操作。 |
| 一致性 | ✅ PASS | 数据模型、3D表现与UI职责分离，命名与模块术语一致。 |
| 范围越界 | ✅ PASS | 改动仅落在 Spec 允许目录；`.gitignore` 补充已同步回 Discuss 与 Spec。 |
| 回归 | ✅ PASS | 全新空仓项目，无既有功能回归面；未改工作区外配置。 |

### 结论

- 通过: 6/6 AC；FAIL 0 条、WARN 0 条。
- 判定: **可收尾**。

## 结案总结 (Wrap-up)

> 由 `/wxc-mini:that-is-all FEAT-XXX` 收尾时填。技术结论、对外接口、模块归档确认、术语锁定。

### 技术结论

> 本 feature 最终采用的关键技术决策（供后来者快速理解“为什么这么做”）。

- 扫雷规则集中在不依赖场景树的 `MinefieldModel`，3D方块和HUD只消费模型状态，以便规则无头测试与后续更换表现。
- 雷在首次揭开时延迟生成，并排除首次格位的八邻域，确保开局安全且通常能形成首轮扩散。
- 每个格位对应一个带碰撞体的 `CellView`，鼠标左右键分别映射揭开与插旗；固定正交相机提供稳定的侧45°观察。
- 第一版固定9×9、10雷，以完整核心循环优先，不引入持久化或外部美术依赖。

### 对外接口 (供其他模块/FEAT 依赖)

| 接口 | 所属模块 | 签名 / 形态 | 说明 |
|---|---|---|---|
| `start_new_game()` | Minefield | `void start_new_game()` | 清空表现并重置模型、HUD和计时。 |
| `reveal_cell()` | Minefield | `void reveal_cell(coord: Vector2i)` | 请求揭开指定格位。 |
| `toggle_flag()` | Minefield | `void toggle_flag(coord: Vector2i)` | 切换指定格位的旗帜状态。 |
| signal `changed` | Minefield | `changed` | 模型可见状态变化后通知表现刷新。 |
| signal `game_finished` | Minefield | `game_finished(won: bool)` | 胜负确定时通知场景展示结局。 |

### 遗留 & 后续

- 可另开 Feature 增加难度配置、移动端手势、音效与主题美术。
- 当前自动验收覆盖规则与无头加载；最终美术和交互手感仍建议在 Godot 窗口中人工体验。
