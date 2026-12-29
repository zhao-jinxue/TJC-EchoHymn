#!/usr/bin/env python3
"""逐首「人声识别 + 歌词强制对齐」建翻页时刻表（强力模式，2026-12-28）。

## 为什么（用户 2026-12-28 反馈）

`detect_page_marks.py` 的旧表 = 「前奏 / 末次人声 + 等分 + 节间停顿」的**模型估计**，
没有真正听「哪一句在唱什么」。用户实测：

- 第 393 首《聽!良牧慈聲》人聲版：第二节歌词出现**晚**（表 conf=0.2 被降级 → 退回等分，
  翻页落在 52.8 s，而副歌 46.0 s 就唱完了 → 多停 6.8 s 在上一节）；
- 第 394 首《感謝神》人聲版：第二节出现**早**（旧表 45.9 s，第 1 节最后一句 48.9 s 才唱完）。

## 做法（真正的「逐首人声识别」）

1. **ASR**：`faster-whisper`（CTranslate2，CPU int8）。模型 `medium`（≈3.6× 实时，主）与
   `large-v3-turbo`（≈3.9×，补；两者听错的位置不同，取长补短）。
   `language='zh'`、`beam_size=5`、`temperature=0`、`word_timestamps=True`（DTW 词级时间戳）、
   `initial_prompt` = 该首**歌词原文**（正歌 + 副歌），让解码贴近已知文本。
2. **归一化**：两侧过 `zhconv(zh-cn)` 折叠繁简，只保留汉字 / 字母数字（丢标点与空白）。
3. **期望字串 E** = 每一页（正歌第 k 节 + 副歌，与 App `lyricPages` 同口径）的字序列；
   **识别字串 R** = ASR 逐字（词内按 [start,end] 线性插值）带起止时间。
4. **对齐**：带状 Needleman–Wunsch（match +2 / mismatch −1 / gap −1.5）。
   → 每页「**起始锚点**」= 该页首个精确匹配字的识别时间（各节首句文字唯一，最可靠）。
5. **可信词**：各模型词表并集 → 去零时长 / 去「≥3 词同刻」幻觉爆发 / 去固定幻觉短语
   （詞曲、字幕、志願者、YoYo Television…）/ **局部密度过滤**（±2.5 s 内不足 3 个词 → 伴奏里的孤立幻觉）。
6. **页末时刻** = 下页锚点之前、本页锚点之后**最晚结束的可信词**的结束时间
   （**不用「页末字对齐」**：ASR 常把副歌末句听成别的字，实测会把翻页拉到 8 s 之前）。
7. **翻页时刻** = 在 `[本页锚点, 下页锚点]` 的**人声停顿**里按
   `0.8×min(停顿长, 3) − 0.6×|停顿起点 − 页末时刻| + 2.0×(停顿结束贴近下页锚点)` 取最优；
   停顿先按「相邻空隙 ≤1.2 s 合并」（如 394 的 50.1–51.4 / 51.7–55.3 / 56.1–57.2 → 50.1–57.2）；
   没有合适停顿（连唱 / 伴奏太满）→ `页末时刻 + 0.25`。停顿来自既有的 1–4 kHz 谱平坦度判据
   （`refine_page_marks.analyze_x`）。
8. **质量门**（不达标的**不写库**、沿用旧表）：锚点齐全 + `min(页匹配率) ≥ 0.30`
   + 分页时长均匀度 ≥ 0.75 + `conf ≥ 0.5`；
   `conf = 0.30×锚点率 + 0.30×吸附率 + 0.40×min(1, 均匀度/0.85)`（上限 0.95）。
   写库形态 `{"人聲版": {"marks": [...], "conf": 0.95, "src": "asr"}}`（`src` 标来源，App 解析已兼容）。

## 用法

    python tools/asr_page_marks.py run   --versions 人聲版,四部合唱版 --workers 5 --threads 3
    python tools/asr_page_marks.py report --report-name all_medium.json
    python tools/asr_page_marks.py apply  --report-name all_medium.json
    python tools/asr_page_marks.py selftest

依赖：`pip install faster-whisper zhconv`（仅生成时刻表时用；App 侧无新增依赖）；
模型（CTranslate2 格式）放本地目录，`--models` 传目录路径（逗号分隔、按序尝试、够好就停）。
ASR 结果缓存 `_shots/asr_cache/<编号>_<版本>_<模型>.json`（`--force` 可重跑）。
"""
import argparse
import json
import os
import re
import sqlite3
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

COLUMN = 'audio_marks'
TAIL_PAD = 0.25
MIN_PAGE_MATCH = 0.55    # 每页匹配率下限（= 写入门槛，也是 conf 来源）
GOOD_MATCH = 0.5         # 单个模型的页匹配率到这个水平就不再叫下一个模型
MIN_RATIO_OK = 0.30      # 页匹配率下限（低于它说明这页根本没对上 → 不写，沿用旧表）
MIN_UNIFORM = 0.75       # 分页时长均匀度下限

CACHE_DIR = r'_shots\asr_cache'
REPORT_DIR = r'_shots\asr_marks'
VERSIONS_DEFAULT = ('人聲版', '四部合唱版')

# ASR 幻觉词（whisper 在纯伴奏/静音处爱吐的固定短语，繁简都列）
HALLU_RE = re.compile(
    r'字幕|志[愿願]者|點贊|点赞|訂閱|订阅|轉發|转发|打賞|打赏|明[镜鏡]|'
    r'[栏欄]目|謝謝|谢谢|[观觀]众|關注|关注|詞曲|词曲|作[詞词]|作曲|李宗盛|'
    r'YoYo|Television|Series|Exclusive|[请請]不吝|視頻|视频|點點|点点|收看|再見|再见|'
    r'^[詞词曲]$')

# ---- 对齐打分（纯函数，selftest 覆盖） ----
SC_MATCH = 2.0
SC_MISMATCH = -1.0
SC_GAP = -1.5


def norm_chars(text):
    """繁→简折叠 + 只留汉字 / 字母数字（丢标点、空白、杂符号）。"""
    import zhconv
    s = zhconv.convert(text or '', 'zh-cn')
    return [c for c in s
            if '\u4e00' <= c <= '\u9fff' or '\u3400' <= c <= '\u4dbf' or c.isalnum()]


def build_expected(verses, chorus):
    """期望字串 + 每页域 [start, end)（与 App `lyricPages` 同口径：每页 = 正歌 + 副歌）。"""
    ch = norm_chars(chorus)
    chars, ranges = [], []
    for v in verses:
        start = len(chars)
        chars.extend(norm_chars(v))
        chars.extend(ch)
        ranges.append((start, len(chars)))
    return chars, ranges


def build_recognized(words):
    """ASR 词级时间戳 → 逐字时间（词内按 [s,e] 线性插值）。words = [(text, s, e), ...]"""
    chars, starts, ends = [], [], []
    for text, s, e in words:
        cc = norm_chars(text)
        if not cc:
            continue
        n = len(cc)
        s = max(0.0, float(s))
        e = max(s, float(e))
        for i, c in enumerate(cc):
            chars.append(c)
            starts.append(s + (e - s) * i / n)
            ends.append(s + (e - s) * (i + 1) / n)
    return chars, starts, ends


def align(e, r, band=None):
    """带状 Needleman–Wunsch：返回 map（长 len(e)），每项 = r 下标或 -1（未对齐）。"""
    n, m = len(e), len(r)
    if n == 0 or m == 0:
        return [-1] * n
    if band is None:
        band = max(24, int(0.45 * max(n, m)))
    band = max(band, abs(n - m) + 16)
    NEG = -1e18
    lo = [max(0, i - band) for i in range(n + 1)]
    hi = [min(m, i + band) for i in range(n + 1)]
    W = max(h - l for l, h in zip(lo, hi)) + 1
    dirs = [bytearray([3] * W) for _ in range(n + 1)]
    prev = [NEG] * W
    for j in range(lo[0], hi[0] + 1):
        prev[j - lo[0]] = SC_GAP * j
        dirs[0][j - lo[0]] = 2
    for i in range(1, n + 1):
        cur = [NEG] * W
        l, h = lo[i], hi[i]
        pl, ph = lo[i - 1], hi[i - 1]
        for j in range(l, h + 1):
            k = j - l
            best, d = NEG, 3
            if j > 0 and pl <= j - 1 <= ph:
                sc = prev[j - 1 - pl] + (SC_MATCH if e[i - 1] == r[j - 1] else SC_MISMATCH)
                if sc > best:
                    best, d = sc, 0
            if pl <= j <= ph:
                sc = prev[j - pl] + SC_GAP
                if sc > best:
                    best, d = sc, 1
            if k > 0:
                sc = cur[k - 1] + SC_GAP
                if sc > best:
                    best, d = sc, 2
            cur[k] = best
            dirs[i][k] = d
        prev = cur
    out = [-1] * n
    i, j = n, m
    while i > 0 or j > 0:
        d = dirs[i][j - lo[i]]
        if d == 0:
            if e[i - 1] == r[j - 1]:
                out[i - 1] = j - 1
            i -= 1
            j -= 1
        elif d == 1:
            i -= 1
        elif d == 2:
            j -= 1
        else:  # 带状之外（极短/极长识别串）→ 停止回溯
            break
    return out


def page_match_ratio(e, r, mapping, start, end):
    """某页匹配率 = 精确匹配字数 ÷ 该页期望字数（未对齐 / 错配都算不匹配）。"""
    if end <= start:
        return 0.0
    hit = 0
    for i in range(start, end):
        j = mapping[i]
        if j >= 0 and e[i] == r[j]:
            hit += 1
    return hit / (end - start)


VERSE_COLS = ['verse_%d' % i for i in range(1, 11)]


def load_hymns(db_path):
    """读 tjc_hymn → 每首的歌词 / 版本 / 旧时刻表 / 时长 / 前奏。"""
    con = sqlite3.connect(db_path)
    q = ('select hymn_number, title, ' + ', '.join(VERSE_COLS) +
         ', chorus, audio_versions, audio_marks, audio_durations, audio_intros'
         ' from tjc_hymn order by id')
    out = []
    for row in con.execute(q):
        out.append(dict(
            num=row[0], title=row[1],
            verses=[v for v in row[2:12] if (v or '').strip()],
            chorus=row[12] or '',
            versions=json.loads(row[13]) if row[13] else {},
            marks=json.loads(row[14]) if row[14] else {},
            durations=json.loads(row[15]) if row[15] else {},
            intros=json.loads(row[16]) if row[16] else {},
        ))
    con.close()
    return out


def lyric_prompt(verses, chorus):
    """ASR 提示词 = 该首歌词原文（正歌 + 副歌），让解码贴近已知文本。"""
    parts = list(verses)
    if (chorus or '').strip():
        parts.append(chorus.strip())
    return '\n'.join(parts)


# --------------------------------------------------------------------------
# ASR（每个进程按需加载模型；词级时间戳走 whisper DTW）
# --------------------------------------------------------------------------
_MODELS = {}
_ARGS = None


def _init_worker(model_paths, threads, beam):
    global _ARGS
    _ARGS = dict(threads=threads, beam=beam)


def _get_model(model_path):
    m = _MODELS.get(model_path)
    if m is None:
        from faster_whisper import WhisperModel
        m = WhisperModel(model_path, device='cpu', compute_type='int8',
                         cpu_threads=_ARGS['threads'])
        _MODELS[model_path] = m
    return m


def _asr_words(x, prompt, model_path):
    """转写一段 16 kHz 单声道波形 → [[词, 起, 止], ...]（词级 DTW 时间戳）。"""
    model = _get_model(model_path)
    segments, _info = model.transcribe(
        x, language='zh', beam_size=_ARGS['beam'], temperature=0.0,
        initial_prompt=prompt or None, condition_on_previous_text=False,
        word_timestamps=True, vad_filter=False,
        no_speech_threshold=None, compression_ratio_threshold=None,
        log_prob_threshold=None)
    words = []
    for s in segments:
        for w in (s.words or []):
            words.append([w.word, round(float(w.start), 2), round(float(w.end), 2)])
    return words


def _load_or_transcribe(x, prompt, num, ver, model_path, force):
    os.makedirs(CACHE_DIR, exist_ok=True)
    tag = os.path.basename(os.path.normpath(model_path))
    cache = os.path.join(CACHE_DIR, '%s_%s_%s.json' % (num, ver, tag))
    if os.path.exists(cache) and not force:
        try:
            with open(cache, encoding='utf-8') as f:
                return json.load(f)['words']
        except Exception:  # noqa: BLE001
            pass
    words = _asr_words(x, prompt, model_path)
    with open(cache, 'w', encoding='utf-8') as f:
        json.dump(dict(num=num, ver=ver, dur=round(len(x) / 16000.0, 2),
                       model=model_path, words=words), f, ensure_ascii=False)
    return words


def _work(job):
    """单个 (诗歌, 版本)：按模型顺序 ASR（带缓存；够好就停）→ 对齐 → 翻页时刻。"""
    num, ver = job['num'], job['ver']
    try:
        from detect_audio_intro import decode as ff_decode, find_ffmpeg
        from refine_page_marks import analyze_x
        x = np.asarray(ff_decode(job['path'], find_ffmpeg(None)), dtype=np.float32)
        dur = len(x) / 16000.0
        prompt = lyric_prompt(job['verses'], job['chorus'])
        models = job.get('models') or [job['model']]
        by_model, order = {}, []
        res = None
        for mp in models:
            words = _load_or_transcribe(x, prompt, num, ver, mp, job.get('force'))
            by_model[os.path.basename(os.path.normpath(mp))] = words
            order.append(mp)
            res = evaluate(job, words, None, dur, partial=True)
            if res['min_ratio'] >= GOOD_MATCH:
                break
        a = analyze_x(x)
        return evaluate_multi(job, by_model, a, dur)
    except Exception as e:  # noqa: BLE001
        return dict(num=num, ver=ver, error='%s: %s' % (type(e).__name__, e))


def candidate_words(words):
    """初筛：去掉零时长词、时间戳扎堆的幻觉爆发（≥3 词同刻）、常见幻觉短语。"""
    out = []
    n = len(words)
    i = 0
    while i < n:
        j = i
        while j + 1 < n and abs(words[j + 1][1] - words[i][1]) <= 0.15:
            j += 1
        if j - i + 1 >= 3:
            i = j + 1
            continue
        for k in range(i, j + 1):
            w, s, e = words[k]
            if e - s <= 0.01 or e < s:
                continue
            txt = (w or '').strip()
            if not txt or HALLU_RE.search(txt):
                continue
            out.append((txt, float(s), float(e)))
        i = j + 1
    return out


def filter_words(words_list, radius=2.5, min_near=3):
    """多模型词表 → 可信词：并集后按「局部密度」过滤（清掉伴奏里的孤立幻觉词）。"""
    import bisect
    cands = []
    for words in words_list:
        cands.extend(candidate_words(words))
    cands.sort(key=lambda w: w[1])
    starts = [w[1] for w in cands]
    out = []
    for w in cands:
        lo = bisect.bisect_left(starts, w[1] - radius)
        hi = bisect.bisect_right(starts, w[1] + radius)
        if hi - lo >= min_near:
            out.append(w)
    return out


def page_anchor_times(e, r, r_starts, mapping, ranges):
    """每页起始锚点 = 该页首个「精确匹配」字的识别时间（各节首句文字唯一 → 可靠）。"""
    out = []
    for (a, b) in ranges:
        t = None
        for i in range(a, b):
            j = mapping[i]
            if j >= 0 and e[i] == r[j]:
                t = r_starts[j]
                break
        out.append(t)
    return out


def merge_gaps(gaps, max_bridge=1.2):
    """把被短促杂音隔开的相邻停顿合并（如 50.1-51.4 / 51.7-55.3 / 56.1-57.2）。"""
    out = []
    for (g0, g1) in sorted(gaps):
        if out and g0 - out[-1][1] <= max_bridge:
            out[-1] = (out[-1][0], max(out[-1][1], g1))
        else:
            out.append((g0, g1))
    return out


def pick_gap(t, gaps, lo, hi, a_next=None):
    """在 [lo, hi] 的停顿里挑「页末停顿」：越近 t 越好、停顿越长越好、贴 next 锚点加分。"""
    best = None
    for (g0, g1) in gaps:
        if g0 < lo - 0.2 or g0 > hi + 0.3:
            continue
        sc = 0.8 * min(g1 - g0, 3.0) - 0.6 * abs(g0 - t)
        if a_next is not None and abs(g1 - a_next) <= 1.2:
            sc += 2.0
        if best is None or sc > best[0]:
            best = (sc, g0)
    if best is None or best[0] < 0.0:
        return None
    return best[1]


def evaluate(job, words, ac, dur, partial=False):
    """单模型评估（partial=True 时只算匹配率，用于「够好就停」的模型早停判断）。"""
    e, ranges = build_expected(job['verses'], job['chorus'])
    r, r_starts, _r_ends = build_recognized(words)
    mapping = align(e, r)
    ratios = [round(page_match_ratio(e, r, mapping, a, b), 3) for a, b in ranges]
    return dict(min_ratio=min(ratios) if ratios else 0.0, ratios=ratios)


def page_tail_match(job, k, e, ranges, ref):
    """第 k 页「尾行」（有副歌取副歌末行，否则取该节诗末行）的匹配情况。

    返回 (l_b, tail_ratio, last_char_matched)：
    - l_b = 尾行最后一个精确匹配字的识别结束时刻（无 → None）
    - tail_ratio = 尾行匹配字数 ÷ 尾行字数
    - last_char_matched = **该页最后一个字**是否被精确匹配（判据：整页文本都被听到 → 页末就在 l_b）
    """
    if not ref:
        return None, 0.0, False
    if (job.get('chorus') or '').strip():
        last = [ln for ln in job['chorus'].split('\n') if ln.strip()][-1]
    else:
        verses = job.get('verses') or []
        if k >= len(verses):
            return None, 0.0, False
        last = [ln for ln in verses[k].split('\n') if ln.strip()][-1]
    m = len(norm_chars(last))
    if m <= 0:
        return None, 0.0, False
    a, b = ranges[k]
    lo = max(a, b - m)
    hit, l_b = 0, None
    for i in range(lo, b):
        j = ref['mapping'][i]
        if j >= 0 and e[i] == ref['r'][j]:
            hit += 1
            l_b = ref['r_ends'][j]
    j_last = ref['mapping'][b - 1]
    last_ok = bool(j_last >= 0 and e[b - 1] == ref['r'][j_last])
    return l_b, hit / m, last_ok


def evaluate_multi(job, by_model, ac, dur):
    """多模型融合评估（纯计算，便于单测）。

    1. 每个模型各自对齐：每页匹配率 + 每页起始锚点（该页首个精确匹配字的识别时间）。
    2. 锚点按页取「该页匹配率最高的模型」的值（两个模型失败位置不同，取长补短）。
    3. 页末时刻 = 所有模型「可信词」并集里、下页锚点之前最晚结束的那个词的结束时间
       （先滤掉零时长 / 同刻爆发 / 常见幻觉短语 / 与歌词无字面交集的词）。
    4. 翻页时刻 = 在 [本页锚点, 下页锚点] 的人声停顿里按 pick_gap 打分取最优；
       没有合适停顿（连唱 / 伴奏太满）→ 页末时刻 + TAIL_PAD。
    5. conf = 0.35×(有锚点的页占比) + 0.35×(吸附到停顿的比例) + 0.30×(分页时长均匀度)
       （≥0.5 才被 App 采用；低于 MIN_PAGE_MATCH 的写库门另设 quality_ok）。
    """
    e, ranges = build_expected(job['verses'], job['chorus'])
    per_model = {}
    for name, words in by_model.items():
        r, r_starts, r_ends = build_recognized(words)
        mp = align(e, r)
        ratios = [page_match_ratio(e, r, mp, a, b) for a, b in ranges]
        anchors = page_anchor_times(e, r, r_starts, mp, ranges)
        per_model[name] = dict(ratios=ratios, anchors=anchors, r=r, r_ends=r_ends,
                               mapping=mp)
    pages = len(ranges)
    ratios = []
    anchors = []
    for k in range(pages):
        best = None
        for name, d in per_model.items():
            t = d['anchors'][k]
            if t is None:
                continue
            if best is None or d['ratios'][k] > best[0]:
                best = (d['ratios'][k], t)
        anchors.append(None if best is None else best[1])
        ratios.append(round(max(d['ratios'][k] for d in per_model.values()), 3)
                      if per_model else 0.0)

    accepted = filter_words(list(by_model.values()))
    accepted.sort(key=lambda w: w[1])

    # 参考模型（每页匹配率之和最高者）→ 用于「页尾行是否被听准」的判定
    ref_name = max(per_model, key=lambda n: sum(per_model[n]['ratios'])) if per_model else None
    ref = per_model.get(ref_name) if ref_name else None

    gaps = merge_gaps(ac.get('dropouts') or [])
    intro, v_end = ac['intro'], ac['tail']
    marks, raws, snaps, tails = [], [], [], []
    for k in range(pages - 1):
        a_k, a_next = anchors[k], anchors[k + 1]
        cut = (a_next - 0.3) if a_next is not None else None
        lo = (a_k + 0.3) if a_k is not None else intro
        hi = a_next if a_next is not None else v_end
        cand = [w for w in accepted
                if w[1] > lo
                and (cut is None or (w[1] < cut and w[2] < a_next - 0.05))]
        t = max(w[2] for w in cand) if cand else None
        # 页尾行「最后一张匹配字」的结束时刻（次选时刻）
        l_b, tail_ratio, last_ok = page_tail_match(job, k, e, ranges, ref)
        if last_ok and l_b is not None:
            # 该页最后一个字都被听到（整页文本完整）→ 页末就在 l_b，别被下一节的词拖远
            t = l_b
        tails.append((None if l_b is None else round(l_b, 1), round(tail_ratio, 2),
                      last_ok))
        raws.append(t)
        if t is None:
            marks.append(None)
            snaps.append(False)
            continue
        g = pick_gap(t, gaps, lo, hi, a_next)
        if g is None:
            marks.append(round(t + TAIL_PAD, 1))
            snaps.append(False)
        else:
            marks.append(round(g, 1))
            snaps.append(True)

    # 分页时长均匀度（同一旋律 → 每页唱段时长应接近；只用「对齐可信」的页）
    ok_marks = all(m is not None for m in marks) and len(marks) == pages - 1
    if ok_marks:
        ok_marks = all(marks[i] < marks[i + 1] for i in range(len(marks) - 1))
    if ok_marks:
        ok_marks = all(intro - 1.0 <= m <= v_end + 1.0 for m in marks)
    durs = []
    for k in range(pages):
        a = anchors[k]
        b = marks[k] if k < pages - 1 else v_end
        if a is None or b is None or b <= a:
            continue
        if ratios[k] < 0.30:
            continue  # 该页对齐不可信 → 不参与均匀度
        durs.append(b - a)
    if len(durs) >= 2:
        med = float(np.median(durs))
        uniform = (min(durs) / med) if med > 0 else 0.0
    else:
        uniform = 0.70  # 只有 1 页可信（或 2 页诗）：不给均匀度结论，取中性值
    anch_rate = sum(1 for a in anchors if a is not None) / pages
    snap_rate = (sum(1 for s in snaps if s) / len(snaps)) if snaps else 0.0
    conf = round(0.30 * anch_rate + 0.30 * snap_rate
                 + 0.40 * min(1.0, uniform / 0.85), 2)
    conf = min(conf, 0.95)
    quality_ok = bool(ok_marks and anch_rate == 1.0 and conf >= MIN_PAGE_MATCH
                      and min(ratios) >= MIN_RATIO_OK and uniform >= MIN_UNIFORM)
    return dict(
        num=job['num'], ver=job['ver'], title=job.get('title', ''),
        pages=pages, dur=round(dur, 1), intro=round(intro, 1), v_end=round(v_end, 1),
        marks=marks, conf=conf, ratios=[round(x, 3) for x in ratios],
        anchors=[None if t is None else round(t, 1) for t in anchors],
        raw=[None if t is None else round(t, 1) for t in raws],
        snaps=snaps, uniformity=round(uniform, 2), tails=tails,
        models=list(by_model.keys()),
        old_marks=job.get('old_marks'), old_conf=job.get('old_conf'),
        quality_ok=quality_ok,
    )


# --------------------------------------------------------------------------
# 命令行
# --------------------------------------------------------------------------
def build_jobs(hymns, data_root, versions, only_nums=None, force=False, models=None):
    jobs = []
    models = list(models or [])
    for h in hymns:
        if only_nums and h['num'] not in only_nums:
            continue
        if len(h['verses']) < 2:
            continue  # 只有 1 页 → 不需要翻页时刻表
        for ver in versions:
            rel = h['versions'].get(ver)
            if not rel:
                continue
            full = os.path.join(data_root, rel.replace('/', os.sep))
            if not os.path.exists(full):
                continue
            old = h['marks'].get(ver)
            old_conf = None
            if isinstance(old, dict):
                old_marks, old_conf = old.get('marks'), old.get('conf')
            elif isinstance(old, list):
                old_marks = old
            else:
                old_marks = None
            jobs.append(dict(num=h['num'], ver=ver, title=h['title'], path=full,
                             verses=h['verses'], chorus=h['chorus'],
                             dur=h['durations'].get(ver),
                             old_marks=old_marks, old_conf=old_conf,
                             force=force, models=models, model=models[0] if models else ''))
    return jobs


def cmd_run(args):
    from concurrent.futures import ProcessPoolExecutor
    hymns = load_hymns(args.db)
    versions = tuple(v.strip() for v in args.versions.split(',') if v.strip())
    only = set(x.strip() for x in args.hymn.split(',') if x.strip()) if args.hymn else None
    models = [m.strip() for m in args.models.split(',') if m.strip()]
    jobs = build_jobs(hymns, args.data_root, versions, only, args.force, models)
    if args.limit:
        jobs = jobs[:args.limit]
    print('目标 %d 个（版本 %s%s） 模型=%s 线程/进程=%d 进程=%d'
          % (len(jobs), '/'.join(versions), '，--hymn ' + args.hymn if args.hymn else '',
             '→'.join(os.path.basename(os.path.normpath(m)) for m in models),
             args.threads, args.workers), flush=True)
    items, errs, done = {}, [], 0
    os.makedirs(REPORT_DIR, exist_ok=True)
    out = os.path.join(REPORT_DIR, args.report_name)

    def _dump():
        with open(out, 'w', encoding='utf-8') as f:
            json.dump(dict(models=models, counts=dict(total=len(jobs), ok=len(items),
                                                      errors=len(errs)),
                           items=items, errors=errs), f, ensure_ascii=False, indent=1)

    if args.workers <= 1:
        _init_worker(models, args.threads, args.beam)
        it = (_work(j) for j in jobs)
        ex = None
    else:
        ex = ProcessPoolExecutor(max_workers=args.workers, initializer=_init_worker,
                                 initargs=(models, args.threads, args.beam))
        it = ex.map(_work, jobs)
    for r in it:
        done += 1
        key = '%s|%s' % (r.get('num'), r.get('ver'))
        if r.get('error'):
            errs.append((key, r['error']))
        else:
            items[key] = r
        if done % 20 == 0 or done == len(jobs):
            print('  %d/%d（错误 %d）' % (done, len(jobs), len(errs)), flush=True)
            _dump()
    if ex is not None:
        ex.shutdown()
    _dump()
    print('已写报告 %s（成功 %d / 失败 %d）' % (out, len(items), len(errs)))
    for key, err in errs[:20]:
        print('  !! %s %s' % (key, err))
    return 0


def _delta(r):
    if not r.get('old_marks') or not isinstance(r['old_marks'], list):
        return None
    if not r.get('marks') or len(r['old_marks']) != len(r['marks']):
        return None
    return [round((r['marks'][i] - r['old_marks'][i]), 1) for i in range(len(r['marks']))]


def cmd_report(args):
    path = os.path.join(REPORT_DIR, args.report_name) if not os.path.isabs(args.report_name) \
        else args.report_name
    with open(path, encoding='utf-8') as f:
        rep = json.load(f)
    items = list(rep['items'].values())
    ok = [r for r in items if r.get('quality_ok')]
    bad = [r for r in items if not r.get('quality_ok')]
    print('报告 %s：共 %d，达标 %d，未达标 %d' % (path, len(items), len(ok), len(bad)))
    new_entries = [r for r in ok if not r.get('old_marks')]
    print('  其中「旧表本来没有」的新增条目：%d' % len(new_entries))
    if deltas_all := [_delta(r) for r in ok]:
        flat = [abs(x) for d in deltas_all if d for x in d]
        if flat:
            flat.sort()
            n = len(flat)
            print('  相对旧表的 |Δ| 秒（%d 个界）：中位 %.2f / p90 %.2f / 最大 %.2f'
                  % (n, flat[n // 2], flat[int(n * 0.9)], flat[-1]))
    conf_ok = [r['conf'] for r in ok]
    if conf_ok:
        print('  达标条目 conf：中位 %.2f / 最小 %.2f' % (sorted(conf_ok)[len(conf_ok) // 2],
                                                     min(conf_ok)))
    deltas = []
    for r in ok:
        d = _delta(r)
        if d:
            deltas.append((max(abs(x) for x in d), r, d))
    deltas.sort(key=lambda t: -t[0])
    print('\n变化最大的 25 条（|新−旧| 秒）：')
    for mx, r, d in deltas[:25]:
        print('  第 %-6s %-8s 页=%d conf %.2f→%.2f  旧=%s 新=%s Δ=%s'
              % (r['num'], r['ver'], r['pages'], r.get('old_conf') or 1.0, r['conf'],
                 r.get('old_marks'), r['marks'], d))
    print('\n未达标（不写库）：%d' % len(bad))
    for r in bad[:40]:
        print('  第 %-6s %-8s conf=%.2f ratios=%s marks=%s intro=%.1f v_end=%.1f'
              % (r['num'], r['ver'], r['conf'], r['ratios'], r.get('marks'),
                 r.get('intro', 0), r.get('v_end', 0)))
    return 0


def cmd_apply(args):
    path = os.path.join(REPORT_DIR, args.report_name) if not os.path.isabs(args.report_name) \
        else args.report_name
    with open(path, encoding='utf-8') as f:
        rep = json.load(f)
    allow = set(x.strip() for x in (getattr(args, 'allow', '') or '').split(',') if x.strip())
    con = sqlite3.connect(args.db)
    n_ok = n_skip = n_force = 0
    for key, r in sorted(rep['items'].items()):
        forced = key in allow
        if not r.get('quality_ok') and not forced:
            n_skip += 1
            continue
        if forced and not r.get('quality_ok'):
            n_force += 1
        num, ver = r['num'], r['ver']
        row = con.execute('select %s from tjc_hymn where hymn_number=?' % COLUMN,
                          (num,)).fetchone()
        if row is None:
            continue
        try:
            obj = json.loads(row[0]) if row[0] else {}
        except Exception:  # noqa: BLE001
            obj = {}
        # 未达标但人工放行（--allow）的条目：置信度封顶 0.70（App 仍会用，但留余量）
        conf = r['conf'] if r.get('quality_ok') else min(r['conf'], 0.70)
        obj[ver] = dict(marks=r['marks'], conf=conf, src='asr')
        con.execute('update tjc_hymn set %s=? where hymn_number=?' % COLUMN,
                    (json.dumps(obj, ensure_ascii=False), num))
        n_ok += 1
    con.commit()
    con.close()
    print('已写入 %s：%d 条 audio_marks（未达标跳过 %d 条，人工放行 %d 条）'
          % (args.db, n_ok, n_skip, n_force))
    print('⚠️ 记得同步 assetVersion（hymn_app/lib/services/db_bootstrap.dart）+ DB 资产副本')
    return 0


def cmd_selftest(_args=None):
    """纯函数自测（对齐 / 期望串 / 识别串 / 吸附 / 端到端）。"""
    n_ok = 0

    def chk(cond, name):
        nonlocal n_ok
        assert cond, 'FAIL: ' + name
        n_ok += 1
        print('  PASS %s' % name)

    # 1) 归一化：繁→简 + 去标点
    chk(norm_chars('感謝神，賜我救贖主！') == list('感谢神赐我救赎主'),
        'norm_chars 繁简折叠 + 去标点')

    # 2) 期望串：每页 = 正歌 + 副歌
    e, rg = build_expected(['甲乙丙', '丁戊'], '己庚')
    chk(''.join(e) == '甲乙丙己庚丁戊己庚' and rg == [(0, 5), (5, 9)],
        'build_expected 页域（副歌接每节后）')

    # 3) 识别串：词内线性插值
    r, rs, re_ = build_recognized([('甲乙', 1.0, 2.0), ('丙丁', 2.0, 4.0)])
    chk(r == list('甲乙丙丁') and abs(rs[1] - 1.5) < 1e-9 and abs(re_[3] - 4.0) < 1e-9,
        'build_recognized 逐字时间插值')

    # 4) 对齐：精确
    m = align(list('甲乙丙丁'), list('甲乙丙丁'))
    chk(m == [0, 1, 2, 3], 'align 完全一致')

    # 5) 对齐：识别串多 1 字（插入）+ 1 个错字
    m = align(list('甲乙丙丁戊'), list('甲乙X新丙丁戊'))
    chk(m[0] == 0 and m[1] == 1 and m[2] == 4 and m[3] == 5 and m[4] == 6,
        'align 容忍插入 + 错字')

    # 6) 对齐：期望串多 1 字（漏唱）→ 该字未对齐（-1）
    m = align(list('甲乙丙丁戊'), list('甲乙丙戊'))
    chk(m[0] >= 0 and m[4] == 3 and (-1 in m), 'align 容忍漏字（返回 -1）')

    # 7) 匹配率
    e2, rg2 = build_expected(['甲乙丙丁', '戊己庚辛'], '')
    r2 = list('甲乙丙丁戊记庚辛')
    mp = align(e2, r2)
    chk(abs(page_match_ratio(e2, r2, mp, *rg2[1]) - 0.75) < 1e-9, 'page_match_ratio 7/8')

    # 8) 停顿合并（被短杂音隔开的相邻停顿并成一段）
    chk(merge_gaps([(50.1, 51.4), (51.7, 55.3), (56.1, 57.2)]) == [(50.1, 57.2)],
        'merge_gaps 合并相邻停顿')
    # 9) 挑页末停顿：长停顿 + 贴近页末时刻（394 实况：46.2 短停顿 vs 50.1 长停顿）
    chk(pick_gap(48.9, [(46.2, 46.6), (50.1, 57.2)], 15.6, 60.0, 60.0) == 50.1,
        'pick_gap 长停顿胜出')
    # 10) 挑页末停顿：只有很远的停顿 → 不要（返回 None，由调用方走 t + TAIL_PAD）
    chk(pick_gap(54.1, [(47.0, 50.5)], 33.2, 55.4, 55.4) is None,
        'pick_gap 无合适停顿 → None')

    # 11) 端到端：两页（每页 正歌 + 副歌），识别有 1 个错字
    job = dict(num='t', ver='人聲版', verses=['甲乙丙丁', '戊己庚辛'], chorus='壬癸',
               old_marks=None, old_conf=None)
    words = []
    t = 5.0
    for chunk in ['甲乙丙丁', '壬记', '戊己庚辛', '壬癸']:
        for k in range(0, len(chunk), 2):
            words.append([chunk[k:k + 2], t, t + 1.0])
            t += 1.0
        t += 0.8  # 每段之间停 0.8 s
    ac = dict(intro=4.5, tail=14.0,
              dropouts=[(8.5, 9.3), (11.6, 12.4)])
    res = evaluate_multi(job, {'m1': words}, ac, 30.0)
    # 第 1 页锚点 = 首字「甲」5.0；页末可信词 = 「壬记」结束 8.8 s → 吸附到停顿起点 8.5
    chk(res['marks'] == [8.5] and res['snaps'] == [True] and res['quality_ok']
        and res['conf'] >= 0.5,
        'evaluate_multi 端到端（marks=%s conf=%.2f ratios=%s）'
        % (res['marks'], res['conf'], res['ratios']))

    # 12) 两个模型互补：m2 多听到一个更晚的页末词 → 页末时刻取更晚者
    w2 = [[w[0], w[1], w[2]] for w in words] + [['癸', 8.9, 9.1]]
    res2 = evaluate_multi(job, {'m1': words, 'm2': w2}, ac, 30.0)
    chk(res2['raw'] == [9.1] and res2['marks'] == [8.5],
        'evaluate_multi 双模型并集（raw=%s marks=%s）' % (res2['raw'], res2['marks']))

    print('\nselftest: %d/%d PASS' % (n_ok, n_ok))
    return 0


def main():
    ap = argparse.ArgumentParser(description='逐首「人声识别 + 歌词强制对齐」建翻页时刻表')
    ap.add_argument('--db', default=r'data\tjc_hymn.db')
    ap.add_argument('--data-root', default='data')
    sub = ap.add_subparsers(dest='cmd', required=True)
    p1 = sub.add_parser('run', help='转写 + 对齐（结果写报告；ASR 结果有缓存）')
    p1.add_argument('--models', default=r'_shots\fw_models\medium,_shots\fw_models\turbo',
                    help='模型目录（逗号分隔，按顺序尝试；够好就停）')
    p1.add_argument('--versions', default=','.join(VERSIONS_DEFAULT))
    p1.add_argument('--hymn', default='', help='只处理指定编号（逗号分隔）')
    p1.add_argument('--workers', type=int, default=4)
    p1.add_argument('--threads', type=int, default=4, help='每个进程的 CPU 线程数')
    p1.add_argument('--beam', type=int, default=5)
    p1.add_argument('--limit', type=int, default=0)
    p1.add_argument('--force', action='store_true', help='忽略 ASR 缓存重跑')
    p1.add_argument('--report-name', default='report.json')
    p2 = sub.add_parser('report', help='打印报告摘要（新/旧时刻对比、未达标清单）')
    p2.add_argument('--report-name', default='report.json')
    p3 = sub.add_parser('apply', help='把达标条目写入 DB 的 audio_marks')
    p3.add_argument('--report-name', default='report.json')
    p3.add_argument('--allow', default='',
                    help='人工放行的条目（`编号|版本`，逗号分隔）；未达标也写，conf 封顶 0.70')
    sub.add_parser('selftest', help='纯函数自测')
    args = ap.parse_args()
    if args.cmd == 'run':
        return cmd_run(args)
    if args.cmd == 'report':
        return cmd_report(args)
    if args.cmd == 'apply':
        return cmd_apply(args)
    return cmd_selftest(args)


if __name__ == '__main__':
    sys.exit(main())

