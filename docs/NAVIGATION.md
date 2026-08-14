# 导航 · 模块库 & 术语库

> 本项目的**模块地图**与**术语字典**。全项目按“模块”组织，每个 Feature 的关键概念都登记为中英对照术语。
>
> **谁维护**：`/wxc-mini:start` `discuss` `spec` `do-it` `that-is-all` `quick` 按各自阶段写入；`/wxc-mini:term-list` 只读展示。

---

## 模块库 (Module Registry)

> 一个“模块”是一块有明确职责边界、对外接口相对稳定的代码/资产集合（autoload / 子系统 / 场景族）。
> 每个 Feature 必须声明**归属模块**（主战场）与**关联模块**（会读/会碰但不主改）。

**模块状态**：🟡 拟建（start/discuss 提出） · 🟢 活跃（do-it 已落地） · 🗑️ 废弃（已移除，保留条目备查）

### 索引表

| 模块 | 职责(一句话) | 关联模块 | 关联 FEAT | 状态 |
|---|---|---|---|---|
| Minefield | 管理覆盖格、埋藏道具、玩家挖掘与棋盘的3D呈现 | EventBus, BossBattle | FEAT-001, FEAT-002, FEAT-003 | 🟢 活跃 |
| EventBus | 按顺序派发结算事件，并等待每一步动效完成后推进队列 | Minefield, BossBattle | FEAT-002, FEAT-003 | 🟢 活跃 |
| BossBattle | 管理Boss血量、挖掘资源、攻击道具和竖屏战斗HUD | Minefield, EventBus | FEAT-003 | 🟢 活跃 |

### 模块详情

> 每个模块一节，字段：职责 / 对外接口（由 that-is-all 定稿，是别的模块能依赖的稳定契约）/ 关联模块 / 关联 FEAT / 关键术语 / **归档线框**（该模块有独立 UI 时，指向 `docs/modules/<Module>/<Page>Wireframe.html`——界面结构的权威单一来源，由 wireframe→that-is-all 融合、quick 同步、wireframe-check 校验）。

### Minefield

- **职责**：管理覆盖格、埋藏道具、玩家挖掘与棋盘的3D呈现。
- **对外接口**：`start_new_game()` 重置整局；`reveal_cell(coord)` 消耗挖掘并翻开3×3；`set_event_bus(bus)` 接入逐步结算；模型信号 `changed` 通知刷新、`game_finished(won)` 通知胜负。
- **关联模块**：EventBus、BossBattle
- **关联 FEAT**：FEAT-001、FEAT-002、FEAT-003
- **关键术语**：[[雷区]]、[[格位]]、[[方块]]、[[侧45°视角]]、[[埋藏物]]、[[探测器]]、[[无人机]]
- **归档线框**：棋盘当前结构随Boss战整合，见 [BossBattleWireframe.html](modules/BossBattle/BossBattleWireframe.html)

### EventBus

- **职责**：按顺序派发结算事件，并等待每一步动效完成后推进队列。
- **对外接口**：`enqueue(kind,payload,resolver)` 排队；`complete_current()` 确认动效完成；`reset()` 清空；`is_busy()` 查询锁定；信号 `event_started(event)`、`event_completed(event)`、`queue_drained`。
- **关联模块**：Minefield、BossBattle
- **关联 FEAT**：FEAT-002、FEAT-003
- **关键术语**：[[事件总线]]、[[结算事件]]
- **归档线框**：—（非独立界面模块）

### BossBattle

- **职责**：管理Boss血量、挖掘次数、攻击道具、胜负和竖屏战斗HUD。
- **对外接口**：`reveal_cell(coord)` 消耗挖掘并翻开3×3；`found_count(type)` 查询发现数；状态 `boss_hp`、`digs_remaining`；信号 `game_finished(won)`。
- **关联模块**：Minefield、EventBus
- **关联 FEAT**：FEAT-003
- **关键术语**：[[Boss战]]、[[挖掘次数]]、[[攻击道具]]、[[补给]]
- **归档线框**：[BossBattleWireframe.html](modules/BossBattle/BossBattleWireframe.html)

---

## 术语库 (Glossary)

> 每个关键概念必须有一条**中英对照**术语，避免同物异名 / 一名多义。
> 术语在 start **初定**、discuss **确认**、spec **锁定**、that-is-all **归档**。锁定后不得随意改名（改名开新 FEAT 或走 quick 并同步全库）。

**术语状态**：🌱 初定 · 🌿 确认 · 🔒 锁定 · ✅ 归档

| 中文 | English | 定义(一句话) | 所属模块 | 来源 FEAT | 状态 |
|---|---|---|---|---|---|
| 雷区 | Minefield | 承载覆盖格、埋藏道具与3D表现的完整棋盘区域 | Minefield | FEAT-001 | ✅ 归档 |
| 格位 | Cell | 棋盘中具有坐标、覆盖状态和埋藏道具的最小逻辑单位 | Minefield | FEAT-001 | ✅ 归档 |
| 方块 | Tile | 与格位对应、供玩家交互并呈现状态变化的3D实体 | Minefield | FEAT-001 | ✅ 归档 |
| 侧45°视角 | Three-quarter View | 从斜上方观察平面雷区与3D方块的固定游戏视角 | Minefield | FEAT-001 | ✅ 归档 |
| 埋藏物 | Buried Item | 预先埋入格位、在翻出时立即产生效果的对象总称 | Minefield | FEAT-002 | ✅ 归档 |
| 普通雷 | Standard Mine | 已于FEAT-003暂停使用；不再生成或参与当前玩法 | Minefield | FEAT-002 | 🗑️ 暂停 |
| 探测器 | Detector | 翻出时额外翻开周围3×3范围的辅助埋藏物 | Minefield | FEAT-002 | ✅ 归档 |
| 无人机 | Drone | 翻出时随机翻开一个尚未翻开格位的辅助埋藏物 | Minefield | FEAT-002 | ✅ 归档 |
| 防护服 | Protective Suit | 已于FEAT-003由补给替代 | Minefield | FEAT-002 | 🗑️ 暂停 |
| 生命 | Life | 已于FEAT-003随普通雷系统暂停使用 | Minefield | FEAT-002 | 🗑️ 暂停 |
| 结算事件 | Resolution Event | 描述一次翻格、扫描、飞行、爆炸或治疗步骤及其目标的数据 | EventBus | FEAT-002 | ✅ 归档 |
| 事件总线 | Event Bus | 排队派发结算事件并等待对应动效完成后再推进下一步的调度器 | EventBus | FEAT-002 | ✅ 归档 |
| Boss战 | Boss Battle | 通过挖掘埋藏武器并制造连锁来削减Boss血量的单局战斗 | BossBattle | FEAT-003 | ✅ 归档 |
| 挖掘次数 | Dig Charge | 玩家可主动选择覆盖格并启动一次3×3翻开波次的剩余次数 | BossBattle | FEAT-003 | ✅ 归档 |
| 攻击道具 | Attack Item | 翻出后自动飞向Boss并造成伤害的火箭、炸弹、钻头或炸药桶 | BossBattle | FEAT-003 | ✅ 归档 |
| 补给 | Supply | 翻出后返还一次挖掘次数的辅助埋藏物 | BossBattle | FEAT-003 | ✅ 归档 |

---

## 约定

- 模块 / 术语的**每一次增删改**都由某个 FEAT（或 quick）驱动，并在本文档留痕（关联 FEAT 列 / 状态列）。
- 术语的“所属模块”应是模块库里存在的模块名；未归属写 `—`。
- 用 `[[术语中文]]` 在模块详情里交叉引用术语。
- 废弃模块 / 淘汰术语**不删行**，改状态为 🗑️，便于回溯“这个名字曾经指什么”。
- **模块归档线框**是该界面当前真实结构的权威单一来源，放 `docs/modules/<Module>/<Page>Wireframe.html`；FEAT 工作线框只是通往它的一次改动记录。任何动了 UI 结构的 FEAT/quick 都必须让归档线框跟上。
