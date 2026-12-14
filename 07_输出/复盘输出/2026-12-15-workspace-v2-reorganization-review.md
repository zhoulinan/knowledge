# Workspace v2 全面梳理建议（设计/规则/机制/流转/存储）

- 日期：2026-12-15
- 盘点人：协调员（owner 指令：先搁置 V-005，重整 workspace 全局再动）
- 证据：新结构实地核对（knowledge 仓、projects 两仓、archive、remotes、Orca 登记、三自动化、inbox）

## 一、设计层（架构骨架）

**优点**：
- 三层模型清晰：人决策（定主战场/拍板）· Orca 执行（Worktree/Worker/Bot）· 观局大脑（判断/落子闸/复盘回写），AGENTS.md 宪法 + 运行总图双入口，Bot 分层阅读权防作用域失效。
- maiten 极好：projects main 只接收合并、knowledge 独立仓 + bare 镜像、archive 分 legacy-v1 / 单项目 / worktree-rescue 三类，remotes 四镜像齐（对账漂移 0）。

**缺口**：
1. `02_领域` 三个子目录（产品与体验/工程规范/运维与自动化）全空——大脑有骨架无血肉。
2. `复盘输出` 只有本盘点报告一份——经验输出断供。
3. `校准账本` 仅 W-001 一行——校准机制空转。

## 二、规则层（重灾区：重构时丢了政策文档）

- 旧 `control/policies` 的四份核心文档在 v2 迁移中**未迁入也未归档，事实上丢失**：task-flow.md（七阶段）、single-track-boundary.md（单写者）、worktree-policy.md、growth-policy.md。knowledge 仓历史只有 3 笔提交（初始化+两份文档提交），证明迁移时只搬了 PARA 目录与模板，没有政策层。
- 新 AGENTS.md 五铁律 + 运行总图三层职责/三档深度/四断点是薄指引，但操作细则（七阶段各阶段动作、单写者边界、worktree 清理条件、reuse>=5 升级流程）无文档载体，只存活在我的 MEMORY.md 与自动化 prompt 的引用里。
- 后果：**规则执法靠记忆而非文档**——交接给新 bot/新机器（owner 曾规划整体复刻）时规则会丢，这正是当初做 v2 想解决的「单一事实源」问题没解决干净。

**建议**：重建四份政策文档入 `knowledge/02_领域/工程规范/`，内容来源=我的 MEMORY.md 复盘记录 + automation prompt 残留引用 + 各项目 AGENTS.md 副本，owner 审后入库。

## 三、机制层（引擎与自动化）

- 引擎四件套（brain-check/orca-sync/index-check/template-diff）在位，orca-sync 本次已修 UTF-8 bug（PS5.1 GBK 捕获 orca UTF-8 JSON，同类 bug 复发一次，下次在引擎层根治）。
- 三自动化（复盘 20:30/分诊 9:30/巡检 9:00）健康，prompt 已迁新路径。
- `.agents/runs/` 残留 5 份旧 team-run JSON；`.agents/teams/team.team.json` 已修（角色区 control/vault→knowledge）。
- **缺口**：单写者边界没文档化（规则层缺口在机制层的投影）；automation 的 missed-run grace 720min 已配，无其他机制缺口。

## 四、流转层（任务生命周期）

- R1+ 流程（七阶段）只存在于模板片段与我的记忆；R0/R1 分档在运行总图三档表里。
- 观局卡/规格/验证报告三件套在项目仓 docs/ 全链路留痕（V-001→V-004 连续四切片实证），流转证据链完整。
- **缺口**：七阶段动作细则文档缺失（同规则层）；items 与 tasks 双轨（Orca items + 项目 task）无对账规则，容易出现 item 开着但 task 已完的漂移（本次 V-004 就手动收过）。

## 五、存储层（数据落点）

- Git 镜像健康；项目 docs（specs/reviews/decisions）证据链全；archive 分类合理。
- 收件箱 2 条过时信号未清：① capricorn 分支早已合入 main（已核：分支已转 backup/*），该条失效；② 重构完成信号——已在 06_地图 落地，可清。
- starfish worktree 证据分支按 V-002 延期保留（明确保留项，非缺口）。

## 六、建议优先级

1. **P0 规则层重建**（四份政策文档 → `02_领域/工程规范/`）：这是「单一事实源」的最后一环，也是整体复刻到新机器时的命门。建议由我起草、owner 审、入库。
2. **P1 知识血肉迁移**：V-001/V-003 复盘经验、codex 验证者故障教训、密钥门模式等从项目仓 docs + 我的 memory 提炼入 02_领域/05_资产，收件箱核销两条过期信号。
3. **P2 模板执法点核对**：确认 99_模板 四件（spec/verify-report/worker-report/case-review）含接口契约与统计口径验收项（V-001 模板升级成果是否随行迁移，需逐文件核）。
4. **P3 items/tasks 对账规则**：补细一条「item 与 task 状态一致性」检查进巡检。
5. V-005（视觉重构）在本梳理落定后重启，item 24 保持不动。

以上如获批准，P0/P1 我即起草文档报审。
