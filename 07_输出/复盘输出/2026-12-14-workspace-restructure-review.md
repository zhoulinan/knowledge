# Workspace 重构盘点报告（legacy v1 → v2）

- 日期：2026-12-14
- 盘点人：协调员
- 背景：owner 完成 workspace 重构（人决策 + Orca 执行 + 观局知识库大脑三层架构），协调员全面盘点并同步。

## 一、新版结构（v2）

| 目录 | 角色 | 状态 |
| :--- | :--- | :--- |
| `AGENTS.md` | 大脑宪法：目录契约 / 分层阅读权 / 五条铁律 / 常用入口 | 就位 |
| `knowledge/` | 观局大脑（独立 git 仓 + bare 镜像 `remotes/knowledge.git`）：PARA 00收件箱~07输出 + 90_引擎 + 99_模板 | 就位，2+1 笔提交 |
| `projects/` | 业务项目主仓（main 只接收合并） | video-control、wb-workbench 两仓均在 main 顶点 |
| `archive/` | 历史系统归档 | legacy-v1-20261214（demo 仓/旧 remotes/runtime）、wb-workbench、worktree-rescue |
| `remotes/` | bare 镜像 | knowledge / video-control / wb-workbench / workbench-knowledge 四镜像 |
| `.agents/` | Orca 运行态元数据（runs/teams） | 保留旧 team 定义 |

## 二、盘点结论

### 正常项
- 三方对账（Git ↔ Orca ↔ 观局大脑）修复后漂移 0、告警 0。
- Orca 登记：workspace / wb-workbench / video-control / knowledge（hidden）四仓，worktreeBasePath 全部一致。
- 自动化 3 个全部运行正常：任务复盘与进化（每日 20:30）、知识库收件箱分诊（每日 9:30）、Workspace 巡检（工作日 9:00，prompt 已指向新版知识库）。
- 项目仓库均干净：video-control main @ f3159d8（V-001/V-003 已收口），wb-workbench main @ 2f8fc32（W 项目全部完成）。
- 模板基线检查：两项目 AGENTS.md / orca.yaml / .worktreeinclude / tools 全齐（sync）。
- 已合并分支：video-control 的 feat/v-003-workshop、executor/executor-2-t1 均已并入 main，分支本体可择期清理（worktree 已无）。

### 发现并修复（本次同步）
1. **`knowledge/01_项目/projects.yaml` 漏登 video-control**：新登记表只有 W 项目，video-control 未登记，导致其对账不覆盖。已补登（id=V，worktreeBase 与 Orca 一致）。提交 7e63895。
2. **orca-sync.ps1 UTF-8 解码 bug**：PS 5.1 按 GBK 解码 orca CLI 的 UTF-8 JSON，三方对账实际报错失效（与 2026-12-12 修过的同类 bug）。已在 `Invoke-OrcaJson` 强制 UTF-8 解码，对账实测恢复。提交 7e63895。
3. **starfish worktree 失效注册**：目录已删但 git worktree 登记残留，已 prune；分支 `workspace/video-control-starfish`（V-002 延期证据）按纪律保留不动。

### 遗留观察（未动，报 owner）
1. **`.agents/teams/team.team.json` 仍是旧团队定义**：policy-keeper 角色指向不存在的 `control` 目录，executor/verifier 职责区已随重构变化。该文件属 Orca 运行态，建议 owner 决定是否退役或改写。
2. **收件箱过时条目**：「wb-workbench capricorn 分支（zhoulinan/w001r-remediation）待收口」实际早已合入 main（39d8c80，分支已转为 backup/*），待知识管家分诊时核销。
3. **观局系统元数据仍在旧名**：Bot specialty 里知识管家仍写 `C:\workspace\vault`，属 Orca 侧登记（我无写权限），建议 owner 顺手改名。
4. **video-control 遗留分支**：feat/v-003-workshop、executor/executor-2-t1 已合并，workspace/elkhorn、workspace/video-control-starfish 为证据保留——分支清理与否请 owner 定夺。
5. `remotes/workbench-knowledge.git` 镜像暂无主仓对应（疑似复制 knowledge 镜像时命名重叠），无害，未动。

## 二·补（同日清理四项遗留，owner 指令）

1. **team.team.json 旧角色定义**：policy-keeper 职责区 `control` → `knowledge`，knowledge-keeper 职责区 `vault` → `knowledge`，goal 同步为观局大脑 × Orca 架构；JSON 校验通过。
2. **知识管家 SOUL.md 旧路径**：vault 四处置换为知识库 PARA 新路径（收件箱/索引/01_项目），运行法引用同步更新。
3. **video-control 已合并分支**：删除 feat/v-003-workshop（034b23d）、executor/executor-2-t1（40a1000）、workspace/elkhorn（b99f11a）三个已并入 main 的分支；workspace/video-control-starfish 按 V-002 延期纪律保留。
4. **workbench-knowledge.git 孤立镜像**：含独立历史（ec27503 等）且无任何仓引用，删除毁内容——按 archive 契约移入 `archive/workbench-knowledge.git` 保留。

清理后 brain-check：告警 0 项，体检通过。

## 三、总结

重构完成了从「control 控制面 + vault 知识库」双目录到「knowledge 单大脑 PARA + projects 主仓」的合并，AGENTS.md 大脑宪法 + orca-sync 三方对账引擎 + 巡检/分诊/复盘三自动化已闭环。本次盘点修复 2 处同步缺口（登记漏项、引擎解码 bug），全绿收口。
