# 专辑模块状态（唯一续接入口）

**更新**：2026-12-27 ｜ **阶段**：**P0 立项与文档骨架（已完成）** ｜ **下一工单**：**P1 爬虫数据层（待开工）** ｜ **分支**：`main`

## 当前

- **P0 完成（2026-12-27）**：新建 `docs/Album/{README,STATE,ALBUM_PLAN,DATA_SPEC}.md`；官网专辑 API 与实测数据落档
  （17 专辑 / 258 曲 / 235 音频 / 23 无音频 / 专辑 6 空 / `music_scores` 全 0）；三张表 DDL、目录与命名规则、
  打包 kind 与自检数字写入 `DATA_SPEC.md`（唯一口径）；**决策点 D1~D5 已列入 `DATA_SPEC.md` §7，尚未裁定**。
- **代码 / 数据库 / UI 一律未动**（本轮只改文档 + 规则 + 会话日志）。

## 下一工单（P1 · 爬虫数据层）

- 新建 `hymn_crawler/album_core/{config,api_client,naming,album_db,sync,playlist}.py` + `hymn_crawler/album_api.py`
  （`--step 1/2/3` + `check`）；DDL 与字段严格照 `DATA_SPEC.md` §3–§4；**不改 `crawler_core/*` 任何函数**。
- 必读：`ALBUM_PLAN.md` 的「P1」一节 + `DATA_SPEC.md` §1~§5。

## 阻塞

- 无（P1 不依赖任何决策点）。**D1（是否全量下载 ≈1.9 GB）与 D2（是否进数据包）须在 P2 开工前裁定**；
  D3/D4/D5 分别在 P4 / P5 / P6 开工前裁定。

## 验收命令（P1）

- `cd hymn_crawler; python -m pytest -c config/pytest.ini test -q`（旧 221 + 新增专辑用例全绿）
- `python album_api.py --step 1; python album_api.py --step 2`
  → `album` 17 行 / `album_track` 258 行 / `album_playlist` 17 行
- `git diff --stat data/tjc_hymn.db` 只应体现新增 3 张表
- `flutter analyze` 0 / `flutter test` 全绿（P1 不碰 App，应保持不变）
