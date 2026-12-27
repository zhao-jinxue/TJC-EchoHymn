# 专辑模块数据口径（DATA_SPEC · 唯一真源）

> 建立：2026-12-27（P0）。**本文件是专辑模块的所有数字与命名的唯一定义处**，
> 代码 / 打包脚本 / 双端自检常量 / 文档都从这里抄，不得各自另定。
> 改本文件 = 改口径 → 必须同步 `ALBUM_PLAN.md` 工单与双端常量（[见 §6](#6-数据包与自检口径)）。

## 1. 官网 API（实测 2026-12-27）

站点为 Nuxt 3 前端 + Laravel 风格 JSON API，**与赞美诗（`/api/hymn*`）完全独立的一套端点**：

| 端点 | 说明 |
| --- | --- |
| `GET /api/album?limit=&page=&category_id=&tag_id=&sort_col=&sort` | 专辑分页列表：`{current_page, data[], total, last_page, per_page}` |
| `GET /api/album/category?limit=&page=&sort_col=&sort` | 专辑分类（当前仅 1 个：id=1 `頌讚`） |
| `GET /api/album/{id}` | 单专辑详情（**响应体直接是对象，没有 `data` 包裹**），含 `album_tracks[]` + `music_scores[]` |
| `POST /api/album/search` | 站内搜索（本模块**不使用**） |

- 请求头：`User-Agent: Mozilla/5.0 …` + `Referer: https://sacredmusic.tjc.org.tw`；`verify=False`（与 hymn 一致）。
- **专辑字段**：`id / no / name / category_id / cover_image(+cover_image_url) / introduction(HTML) /
  buy_url / publish_at / created_at / updated_at / status / category{id,name} / tags[] / publishers[] / artists[]`。
- **曲目字段**：`id / album_id / name / lyric(HTML) / introduction(HTML) / track_number / audio_file(+audio_file_url) /
  play_count / click_count / tags[] / composers[] / lyricists[] / arrangers[] / created_at / updated_at`。
- **曲目没有的字段（关键）**：**没有时长**（下载后用 mutagen 读，同 `crawler_core/audio_duration.py` 的口径）、
  **没有曲谱 / 简谱 / 五线谱**（`music_scores` 实测 17 张专辑全为 `[]`）、**没有与 474 首的编号关联**。
- 音频直链形如 `https://sacredmusic.tjc.org.tw/storage/uploads/album/audio/<md5>.mp3`（全部 `audio/mpeg`，
  单曲 7~11 MB，HTTP 200 + `Content-Length` 可用，可作探测判据）。

## 2. 实测数据规模（2026-12-27）

| 指标 | 数值 |
| --- | --- |
| 专辑数 | **17**（id 1–6、8–18，**缺 id=7**；`no` 与 id 同值） |
| 曲目数 | **258** |
| 有音频曲目 | **235**（全 mp3，粗估 ≈ **1.9 GB**） |
| 无音频曲目 | **23**（专辑 2 全 12 首 · 专辑 4 六首 · 专辑 5 五首） |
| 空专辑 | 专辑 **6**（`album_tracks` 为空） |
| `music_scores` | 17 张全为 `[]` → **专辑无谱面** |
| 专辑分类 | 仅 1 个（`頌讚`） |

> 数字会随官网更新变化：**P1 落库后以 DB 实测为准**，本表的「口径」部分（命名 / 表结构 / 规则）不随数字变。

## 3. 数据库表（写进同一份 `data/tjc_hymn.db`，前缀 `album_`）

三张表全部 `CREATE TABLE IF NOT EXISTS`，与既有 7 张表**零交集**（不放宽 `tjc_hymn` 任何约束）。

```sql
-- ① 专辑主表
CREATE TABLE IF NOT EXISTS album (
  album_id        INTEGER PRIMARY KEY,        -- 官网 id（跟着官网走，不自增）
  no              TEXT    NOT NULL DEFAULT '',
  name            TEXT    NOT NULL DEFAULT '', -- 专辑名（以官网为准）
  dir_name        TEXT    NOT NULL DEFAULT '', -- 素材目录名，naming 单源生成（如 A01_你知道嗎）
  category_id     INTEGER,
  category_name   TEXT    DEFAULT '',
  cover_path      TEXT    DEFAULT '',          -- 'Hymn_Downloads/A01_…/A01_封面.png'（相对 data/，/ 分隔）
  introduction    TEXT    DEFAULT '',          -- HTML 去标签纯文本
  buy_url         TEXT    DEFAULT '',
  publish_at      TEXT    DEFAULT '',
  status          TEXT    DEFAULT '',
  tags            TEXT    DEFAULT '[]',        -- JSON 名称数组
  publishers      TEXT    DEFAULT '[]',
  artists         TEXT    DEFAULT '[]',
  track_count     INTEGER DEFAULT 0,           -- 官网曲目条数
  audio_count     INTEGER DEFAULT 0,           -- 已下载音频数
  site_updated_at TEXT    DEFAULT '',          -- 官网 updated_at（增量水位）
  api_raw         TEXT    DEFAULT '',          -- 官网专辑 JSON 原文（可离线回填）
  updated_at      TEXT    DEFAULT ''
);

-- ② 曲目表
CREATE TABLE IF NOT EXISTS album_track (
  album_id       INTEGER NOT NULL,
  track_no       INTEGER NOT NULL,             -- track_number（1 起）
  track_id       INTEGER,                      -- 官网 track id（留痕）
  name           TEXT    DEFAULT '',
  lyric          TEXT    DEFAULT '',           -- HTML → 纯文本，段间 \n（App 当「单页歌词」用）
  introduction   TEXT    DEFAULT '',
  lyricists      TEXT    DEFAULT '[]',
  composers      TEXT    DEFAULT '[]',
  arrangers      TEXT    DEFAULT '[]',
  audio_url      TEXT    DEFAULT '',           -- 官网直链（下架置空，另在报告里留 _unavailable）
  audio_path     TEXT    DEFAULT '',           -- 'Hymn_Downloads/A01_…/A01_01_曲名.mp3'
  audio_duration REAL,                         -- 秒（mutagen；NULL = 未下载 / 未测）
  audio_status   TEXT    DEFAULT 'pending',    -- pending / completed / failed / no_source / removed
  api_raw        TEXT    DEFAULT '',
  updated_at     TEXT    DEFAULT '',
  PRIMARY KEY (album_id, track_no)
);

-- ③ 「专辑歌单」（结构 = hymn_category 的同构体，App 侧可复用 parseHymnRefs）
CREATE TABLE IF NOT EXISTS album_playlist (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  category    TEXT    NOT NULL,                -- 一级：固定 '專輯'
  subcategory TEXT    NOT NULL,                -- 二级：专辑名（sanitize 后，与 album 一一对应）
  album_id    INTEGER NOT NULL,
  tracks      TEXT    NOT NULL DEFAULT '[]',   -- JSON: [{"曲名": "A01-01"}, …]（编号 = 专辑码-曲号）
  updated_at  TEXT    NOT NULL
);
```

**表设计要点**

- **编号空间隔离**：曲目编号 = `A<专辑号两位>-<曲号两位>`（如 `A01-01`）。`A` 前缀与 474 首的纯数字编号
  （含 `51_a` 变体）不可能撞号 → 搜索 / 歌单 / 自检 / 形态探测都不会误认。
- **`tracks` 的 JSON 与 `hymn_category.hymns` 完全同构**（`[{标题: 编号}]`）→ Dart 侧直接 `parseHymnRefs`，零新解析代码。
- **时长**：`audio_duration`（秒，REAL），下载后由 mutagen 读；与诗歌的 `audio_durations`（JSON，按版本）不同，
  专辑是**一曲一文件**，故用标量列。
- **`playlist_hymn`（用户个人歌单）永不触碰**（覆盖升级的既有口径不变）。

## 4. 目录与命名（`album_core/naming.py` 单源）

```text
data/
├── tjc_hymn.db                                  # 共用（+3 张 album_* 表）
└── Hymn_Downloads/
    ├── A01_你知道嗎/                             # 专辑目录：A + 两位专辑号
    │   ├── A01_01_你知道嗎.mp3                  # 曲目：A<NN>_<曲号两位>_<曲名>.mp3
    │   ├── A01_02_假如我有一雙鞋.mp3
    │   ├── A01_封面.png                         # 官网 cover（jpg）→ Pillow 转 PNG
    │   └── checksums.json                       # 复用 crawler_core.checksums（自动纳入扫描）
    └── api_cache/album/{list_p01.json, album_01.json}
```

| 对象 | 规则 | 例 |
| --- | --- | --- |
| 专辑目录 | `A{album_id:02d}_{sanitize(name)}` | `A01_你知道嗎` |
| 曲目文件 | `A{album_id:02d}_{track_no:02d}_{sanitize(name)}.mp3` | `A01_02_假如我有一雙鞋.mp3` |
| 封面文件 | `A{album_id:02d}_封面.png` | `A01_封面.png` |
| 库内相对路径 | `Hymn_Downloads/<目录>/<文件>`，**`/` 分隔**（`naming.db_rel_path`） | `Hymn_Downloads/A01_你知道嗎/A01_01_你知道嗎.mp3` |
| 曲目编号（歌单用） | `A{album_id:02d}-{track_no:02d}` | `A01-01` |
| 爬虫产物 | `hymn_crawler/data/{album_report.json, album_diff.json, album_url_map.txt}` | — |

**规则说明**

- `sanitize` 复用 `crawler_core.naming.sanitize`（只留字母/数字（含 CJK）/空格/`_`/`-`）。
- 素材**只落 `data/`**，禁止在 `hymn_crawler/` 下另建 `Hymn_Downloads/` 或 DB（与诗歌同一条禁令）。
- 音频保持 **mp3**（官网即 mp3，不转 m4a；响度归一化用既有 `tools/normalize_audio_loudness.py`，
  原文件备份 `_shots/audio_orig/`，|增益| < 0.3 dB 自动跳过）。
- `data/Hymn_Downloads/**` 已被 `.gitignore` 忽略（仅放行 `*.json` 与 `url_map.txt`）→
  专辑音频/封面**不入库**，`checksums.json` 入库。

## 5. 增量与差异处理口径

| 情形 | 规则 |
| --- | --- |
| 增量水位 | `album.site_updated_at`（官网 `updated_at`）；配合 `api_cache/album/` TTL（沿用 `API_CACHE_MAX_AGE_HOURS`=24h） |
| 官网**清空**字段（introduction / buy_url / 作者等） | **保留本地旧值**（空值守卫） |
| 官网**改名**（专辑名 / 曲名） | 以官网为准同步 DB；**目录不改名**（`dir_name` 已定则沿用，改名要单独跑工具，同 `fix_hymn_titles_from_pdf.py` 的先例） |
| 官网**下架曲目** | `audio_status='removed'`，**音频文件保留**，不参与「缺失」统计 |
| 官网**无音频**（23 首） | `audio_status='no_source'`，不重试、不计缺失；歌单保留该曲目但 UI 提示「暂无音频」 |
| 官网新增曲目 / 专辑 | 走正常 UPSERT；`album_playlist` 刷新 |
| **不做**换版人工对账 | 专辑没有实体出版书对照，官网是唯一来源；只写差异报表 `hymn_crawler/data/album_diff.json` 供发版前人工过目 |
| 与诗歌的关系 | **完全不联动**：不改 `tjc_hymn` / `hymn_category` 的任何行 |

## 6. 数据包与自检口径

**数据包（`tools/build_android_media_packs.py`）**

| 项 | 值 |
| --- | --- |
| 新 `kind` | `album` |
| 包名 | `album-part1.zip` + `album-part2.zip`（**按体积对半**，同 vocal 的 `split_by_size` 做法） |
| 包内路径 | 与 DB 一致：`Hymn_Downloads/A<NN>_…/<文件>`（含 17 个封面 PNG） |
| 清单 | 首条目 `ECHOHYMN-MANIFEST.json`，`kind='album'`、逐文件 sha256 |
| 现有包 | 旧 6 包（scores-all / piano-0-237 / piano-238-474 / vocal-part1 / vocal-part2 / chords-all）**哈希不得变化** |

**导入白名单（`MainActivity.kt`）**

| 项 | 值 |
| --- | --- |
| `manifestKind()` | 白名单加 `album` |
| `packAllowed(path, "album")` | 放行 `^A\d{2}_\d{2}_.*\.mp3$` 与 `^A\d{2}_封面\.png$`（其余一律拒绝） |
| `categoryOf()` 兜底 | `A<NN>_` 前缀 → `album` |

**自检数字（双端同源，`CATEGORY_META` ↔ `kDesktopPackExpectedCounts`）**

| kind | 应有条目 | 构成 |
| --- | --- | --- |
| `album` | 235 音频 + 17 封面 = **252** | 以 P2 实测落库数为准（官网变动则同步改本表 + 双端常量 + 单测） |
| 旧 4 类 | **948 / 474 / 769 / 472 不变** | 专辑不影响 |

**App 侧数据链路（P4 起）**

- `DbBootstrap.assetVersion` **12 → 13**（改库必 bump）。
- `desktop_db_sync.dart` 的「内容表」白名单**必须加** `album` / `album_track` / `album_playlist`（否则老用户覆盖升级后新表为空）。
- `sqlite_repository` 只**新增**只读方法：`getAllAlbums()` / `tracksOfAlbum(id)` / `getAllAlbumPlaylists()`。
- 播放（P6）：`AlbumTrack → Hymn` 适配器（`hymnNumber='A01-01'`、单页歌词、`audioVersions={'專輯版': path}`、
  谱面字段全空），可播版本判据对 **`A` 前缀编号**放行 `專輯版`（唯一豁免，不改 474 首任何分支）。

## 7. 决策点 D1~D5（**待人工裁定**，AI 不得自行选定）

| 编号 | 议题 | 选项 | 建议默认 | 需在何时裁定 | 状态 |
| --- | --- | --- | --- | --- | --- |
| **D1** | 专辑音频是否**全量下载**（≈1.9 GB） | (a) 全量 235 首 (b) 只下部分专辑 (c) 暂不下载 | **(a) 全量**（与「474 首素材齐全」同口径） | P2 开工前 | ⬜ 未裁定 |
| **D2** | 是否**进现有数据包体系** | (a) 进 `album-part1/2`（总体积 4.02 GB → ≈6 GB） (b) 单独给 `album-all.zip` (c) 不进包（用户自取） | **(a) 进，按体积对半** | P3 开工前 | ⬜ 未裁定 |
| **D3** | 专辑表是否**进代码仓库 DB 资产**（`assets/data/tjc_hymn.db`，`assetVersion` 12→13） | (a) 进 (b) 不进（用户自建） | **(a) 进**（DB 增量 < 2 MB，素材在包外） | P4 开工前 | ⬜ 未裁定 |
| **D4** | UI 入口形态 | (a) **第 4 栏 Tab「专辑」**（`albumCount==0` 时不显示） (b) 嵌进「默认歌单」一级分类 | **(a) 第 4 栏**（语义清晰；老数据包用户零感知） | P5 开工前 | ⬜ 未裁定 |
| **D5** | 播放接入路线 | (a) **适配器**（`AlbumTrack → Hymn` + A 前缀豁免） (b) 独立播放通道 (c) 队列元素抽象化 | **(a) 适配器**（改动最小、通知栏/媒体键/蓝牙自动继承） | P6 开工前 | ⬜ 未裁定 |

**裁定方式**（人工）：把上表「状态」改为 `✅ 已裁定（<选择>，<日期>）`，并把结论写入 `docs/Album/STATE.md` 的「当前」段；
若选了非默认项，同时更新受影响的工单验收命令（`ALBUM_PLAN.md`）与本文件 §6 的数字。
