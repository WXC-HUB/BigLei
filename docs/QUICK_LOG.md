# Quick 小改记录

> 由 `/wxc-mini:quick` 维护。记录**不值得单开 FEAT**的小改动（bugfix / 文案 / 微调 / 小重构），每条必须留痕并同步相关文档。
>
> 判定：能一次做完、不引入新模块、不改稳定对外接口、不需要“讨论→spec”的，走 quick；否则走 `/wxc-mini:start`。

| # | 日期 | 摘要 | 涉及模块 | 涉及术语 | 改动文件 |
|---|---|---|---|---|---|
| 1 | 2026-08-14 | 修复鼠标划过使已揭开空白格恢复覆盖颜色 | Minefield | 方块、格位 | `scripts/cell_view.gd`, `tests/test_minefield.gd`, `docs/features/wireframes/FEAT-001-GameWireframe.html`, `docs/modules/Minefield/GameWireframe.html` |
| 2 | 2026-08-14 | 调整 Boss 战棋盘相机朝向并启用透视投影，使地图转正且保留近大远小 | BossBattle, Minefield | 侧 45° 透视视角 | `scripts/main.gd`, `docs/modules/BossBattle/BossBattleWireframe.html` |
| 3 | 2026-08-14 | 用透明背景 Q 萌半身 Boss 替换舞台占位图，并加入漂浮、受击闪色抖动与回弹 | BossBattle | Boss 立绘、舞台背景、受击动效 | `assets/art/jade_boss.png`, `scripts/main.gd` |
| 4 | 2026-08-14 | 单次点击改为只揭一格；揭开空格显示邻近七类埋藏物总数，道具保持覆盖直至手动或被道具效果揭开；新增摄像机朝向图标面片与 Boss 白描边 | BossBattle, Minefield | 揭格、邻近数字、埋藏物图标、Boss 立绘 | `scripts/minefield_model.gd`, `scripts/cell_view.gd`, `scripts/main.gd`, `assets/art/items/*.png`, `assets/art/jade_boss_outlined.png`, `tests/test_minefield.gd` |
| 5 | 2026-08-14 | 恢复经典零格连续展开体验：只扩散普通空格与边缘数字，不自动揭开埋藏物；取消挖掘次数消耗和次数耗尽失败 | BossBattle, Minefield | 空白扩散、无限挖掘、补给 | `scripts/minefield_model.gd`, `scripts/main.gd`, `tests/test_minefield.gd` |
