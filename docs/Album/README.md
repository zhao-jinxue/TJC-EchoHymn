# 🎵 专辑模块（Album）文档索引

> 立项：2026-12-27 ｜ 数据来源：真耶穌教會聖樂网 **【專輯】** 模块（`https://sacredmusic.tjc.org.tw/album`）
> 与【讚美詩】（474 首）是**两个完全独立的内容源**：共用 `data/tjc_hymn.db`、共用 `data/Hymn_Downloads/`，
> 但**表结构、目录命名、打包 kind、自检口径各自独立**。

## 目录

| 文档 | 用途 |
| --- | --- |
| [STATE.md](STATE.md) | 📍 **唯一续接入口**（≤40 行）：当前阶段 / 下一工单 / 阻塞 / 验收命令 —— 每会话先读、离开前更新 |
| [ALBUM_PLAN.md](ALBUM_PLAN.md) | 🧭 规则与工单：阶段 P0~P7、每工单范围与验收、风险 R1~R7、禁读清单、会话提示词模板 |
| [DATA_SPEC.md](DATA_SPEC.md) | 📐 **唯一口径表**：官网 API / 三张表 DDL / 目录与命名 / 打包与自检数字 / **决策点 D1~D5（待裁定）** |

## 现状（2026-12-27，P0 完成）

- 只做了 **P0（立项 + 文档骨架）**：代码 / 数据库 / UI **一行未动**。
- 官网专辑实测：**17 张专辑**（id 1–6、8–18，缺 7）· **258 首曲目** · **235 首有音频**（全 mp3，≈1.9 GB）·
  **23 首无音频**（专辑 2 全 12 首、专辑 4 六首、专辑 5 五首）· 专辑 6 曲目数 0 ·
  `music_scores` 17 张全为 0（**专辑没有曲谱 / 简谱**）。
- 后续工单：P1 爬虫数据层 → P2 下载与音频处理 → P3 打包与自检口径 → P4 App 数据层 → P5 UI 浏览 →
  P6 播放接入 → P7 发布（见 `ALBUM_PLAN.md`）。
- **决策点 D1~D5 尚未裁定**（`DATA_SPEC.md` §7）——进入对应阶段前由人工拍板，AI 不得自行选定。

## 相关（既有）文档

- `docs/knowledge/PROJECT_LAYOUT.md` §五（`hymn_crawler/` 边界）· §五之二（`album_core/` 边界，预留）
- `docs/Android/STATE.md` / `docs/Android/ANDROID_PLAN.md` —— 诗歌（474 首）主线；专辑模块**不改动**其口径与数字
- `hymn_crawler/README.md` —— 诗歌爬虫（`crawler_api.py --step 1-12`）
