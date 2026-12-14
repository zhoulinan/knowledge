# Worktree 清理纪律（收口时执行）

> 本文档定 worktree 与分支的清理条件，防残留堆积。先例：W 项目与 V 项目连续切片实证。

## worktree 清理条件（收口时逐项核，全部满足才可清理）
1. 分支已并入 main（merge-base 验证）。
2. worktree 无未提交改动（git status 干净；报告截图等证据先入库 main 再清）。
3. 无证据残留（验证报告/复盘已入库 docs/reviews 或 knowledge）。
4.worktree 目录无进程锁（uvicorn/vite 等服务进程先停）。

## 分支保留（不清理，进已排除清单或标注保留理由）
- 未合并分支：保留（证据/延期/待 owner 定夺）。
- 延期任务的证据分支（如 workspace/video-control-starfish）：按延期纪律保留，保留理由写进已排除清单。
- 已合并分支：合并收口时可删（git branch -D 安全，因为 main 已含全部内容）。

## 清理前置核（审计教训，2026-12-15）
- worktree 清理前必须核「**验证者报告已入库 main**」——验证者报告常写在工作树未提交，先清 worktree 即丢证据（V-004 实证：验证报告丢失，靠 dispatch 回报+审计重建）。
- 清理 checklist 增列：git status 干净 + **验证者报告在 main docs/reviews 存在**。

## 失败处理
- 目录被进程锁无法删：先停进程再删；进程停不掉（不可杀）不硬删，git worktree prune 注销登记，目录留着报 owner。
- 清理受阻不阻塞合并收口（证据已入库即可，冷清目录属后续事项）。

## 禁止
- 有未提交改动硬删 worktree（证据丢失）。
- worktree 政策被后续迭代绕过（清理条件不满足时「差不多就清」）。
