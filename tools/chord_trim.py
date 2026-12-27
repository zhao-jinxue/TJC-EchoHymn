#!/usr/bin/env python3
"""和弦图（`<编号>_和弦.png`）净边核心算法：去噪点 + 去多余横/竖线 + 按内容包围盒裁白边。

## 为什么需要（2026-12-27 用户反馈）

`tools/build_chord_images.py` 原先的裁白边 = `bbox_trim()`：**直接按 `灰度 < 245` 的包围盒裁**。
PDF 内嵌位图里有两类「非歌词」像素，会把包围盒撑大 → 白边裁不干净：

1. **扫描噪点**（1 像素脏点 / 十几像素的墨渍）：一处脏点就能把整条边的包围盒顶出去
   （如 `1_和弦.png` 左上角 1 个像素的脏点 → 顶部多留 140px、左侧多留 169px）；
2. **多余横线**（页面级虚线/实线，如 `261_和弦.png` 顶部的虚线、`99_和弦.png` 底部的实线）：
   横线常常横贯整页 → 左右/底部包围盒被它撑满，且线本身是多余笔画。

## 本模块的口径（确定性判据，不依赖视觉模型）

- `INK = 200`：灰度 < 200 才算**墨迹**（淡噪点直接被阈值滤掉）；
- **横线/竖线**（页面级多余线）：候选 = 某一行（列）墨迹数 ≥ `RULE_COVER`(45%) × 边长且厚度 ≤ `RULE_MAX_THICK`(8)；
  再用两条**版面判据**确认，避免误伤简谱下划线（连续横线，如 27/137 里覆盖率 50~63% 的 `— — —`）与
  连音线（带弧形端点的长线，如 20/320）：
  - 墨迹**触及左边 2% 以内**（页面级横线是从页面左边开始的，下划线/连音线总有左侧缩进 ≥ 3.5%）；或
  - **贴图像上/下边 ≤ 45px** 且两侧 3~12 行基本空白（页面底部那条线，与正文隔着空白）；
  线的像素用上下（左右）相邻行（列）的**较暗者**替换（「保留笔画连续性」的内插），
  这样穿线处的歌词笔画不会被打断，线本身被抹掉；
- **孤立噪点**：连通域面积 < `SPECK_AREA`(150) 且与最近「大块内容」（面积 ≥ SPECK_AREA）
  的包围盒间距 > `SPECK_GAP`(45) → 判为噪点，从包围盒计算中剔除（真实标点/简谱点紧挨着正文，不会被误杀）；
- 最后按剩余内容的包围盒裁切，四周留 `PAD`(24) 像素白边（与原口径一致）。

被 `tools/trim_chord_images.py`（既有图片批量审计/修复）与
`tools/build_chord_images.py`（PDF 重建时的裁白边）共用，保证「重建」与「修复」同一口径。
"""
import numpy as np
from PIL import Image

WHITE = 245  # 灰度 >= 此值视为白（与 build_chord_images.py 原口径一致）
INK = 200  # 灰度 < 此值才算「墨迹」——滤掉淡噪点
PAD = 24  # 裁剪后四周保留的白边（像素）
RULE_COVER = 0.45  # 单行/列墨迹占边长比例 >= 此值 + 触及页边 → 页面级横/竖线
RULE_COVER_WIDE = 0.15  # 更淡的（虚线/点线）页面级线的覆盖率下限（须贯穿整页或贴边且孤立）
RULE_EDGE_COVER = 0.075  # 线带边缘行（抗锯齿 / 虚线弱行）的并入下限
RULE_MAX_THICK = 8  # 线带最大厚度（行/列数），超过视为正文而非线
RULE_EDGE_FRAC = 0.02  # 线带墨迹触及左边（/上边）2% 以内 → 页面级横线（/竖线）
RULE_EDGE_PX = 45  # 线带距图像上/下边 45px 以内 → 贴边的页面级横线
RULE_GAP_ROWS = (3, 12)  # 邻域检查：线带上下 3~12 行
RULE_GAP_MAX = 0.05  # 邻域墨迹占边长比例上限（线在空白处才可能是页面级线）
REMNANT_RUN_MAX = 10  # 线带相邻行里长度 ≤ 此值的游程视为虚线余墨（可抹），更长的当归笔画保留
SPECK_AREA = 150  # 小于此面积的连通域可能是噪点
SPECK_GAP = 45  # 与最近大块内容的间距超过此值 → 判为孤立噪点


# ---------------------------------------------------------------- 线检测

def _line_bands(counts, length, cover, edge_cover, max_thick):
    """一维投影里「几乎占满整行/整列且很薄」的候选线带 → [(start, end)]（含端点）"""
    thr = cover * length
    thr_edge = edge_cover * length
    bands = []
    i, n = 0, len(counts)
    while i < n:
        if counts[i] < thr:
            i += 1
            continue
        j = i
        while j + 1 < n and counts[j + 1] >= thr_edge:
            j += 1
        if j - i + 1 <= max_thick:
            bands.append((i, j))
        i = j + 1
    return bands


def _isolated(ink, a0, a1, span, horizontal):
    """线带两侧 3~12 行（列）是否基本空白（页面级线浮在空白处，简谱下划线紧贴数字）"""
    total = ink.shape[1] if horizontal else ink.shape[0]
    lim = RULE_GAP_MAX * total
    lo, hi = RULE_GAP_ROWS
    segs = []
    if a0 - hi >= 0 or a0 - lo > 0:
        segs.append((max(0, a0 - hi), max(0, a0 - lo + 1)))
    if a1 + lo < span:
        segs.append((min(span, a1 + lo), min(span, a1 + hi + 1)))
    for (s, e) in segs:
        if e <= s:
            continue
        block = ink[s:e, :] if horizontal else ink[:, s:e]
        if block.sum(axis=1 if horizontal else 0).max() > lim:
            return False
    return True


def _confirm_h(ink, y0, y1):
    """横线带确认（三条版面判据，见模块 docstring）"""
    h, w = ink.shape
    band = ink[y0:y1 + 1]
    cols = np.flatnonzero(band.any(axis=0))
    if len(cols) == 0:
        return False
    cov = band.sum(axis=1).max() / w
    x0, x1 = cols[0] / w, cols[-1] / w
    if cov >= RULE_COVER and x0 <= RULE_EDGE_FRAC:  # 从页左起、占满半行
        return True
    if cov >= RULE_COVER_WIDE and x0 <= RULE_EDGE_FRAC and x1 >= 1 - RULE_EDGE_FRAC:
        return bool(_isolated(ink, y0, y1, h, True))  # 淡虚线，但贯穿整页且在空白处
    near = (y0 <= RULE_EDGE_PX) or (y1 >= h - 1 - RULE_EDGE_PX)
    return bool(near and cov >= RULE_COVER_WIDE and _isolated(ink, y0, y1, h, True))


def _confirm_v(ink, x0, x1):
    """竖线带确认：**必须是贯穿整页高度的孤立竖线**（更严——和弦谱的竖线都是小节线/结束线，
    是正文，绝不能被误抹）"""
    h, w = ink.shape
    band = ink[:, x0:x1 + 1]
    rows = np.flatnonzero(band.any(axis=1))
    if len(rows) == 0:
        return False
    cov = band.sum(axis=0).max() / h
    y0, y1 = rows[0] / h, rows[-1] / h
    if cov < RULE_COVER:
        return False
    if y0 > RULE_EDGE_FRAC or y1 < 1 - RULE_EDGE_FRAC:
        return False
    return bool(_isolated(ink, x0, x1, w, False))


def find_rules(ink):
    """墨迹掩码 → (横线带 [(y0, y1)], 竖线带 [(x0, x1)])（只返回页面级多余线）"""
    h, w = ink.shape
    hr = _line_bands(ink.sum(axis=1), w, RULE_COVER_WIDE, RULE_EDGE_COVER, RULE_MAX_THICK)
    vr = _line_bands(ink.sum(axis=0), h, RULE_COVER_WIDE, RULE_EDGE_COVER, RULE_MAX_THICK)
    return ([b for b in hr if _confirm_h(ink, *b)],
            [b for b in vr if _confirm_v(ink, *b)])


def _span_keep(out, near, far, axis):
    """线带外「远离线」的两行（列）里是否有墨迹 → keep 掩码（沿带方向膨胀 2 像素）。

    有笔画穿过线带时，线带外侧远处仍有墨迹 → keep=True（保护）；页面级线是孤立的 →
    外侧远处空白 → keep=False（可安全抹掉）。
    """
    keep = np.zeros(out.shape[1] if axis == 'h' else out.shape[0], dtype=bool)
    for idx in (near, far):
        if idx is None:
            continue
        line = out[idx] if axis == 'h' else out[:, idx]
        keep |= (line < INK)
    dil = keep.copy()
    for _ in range(2):
        nxt = dil.copy()
        nxt[1:] |= dil[:-1]
        nxt[:-1] |= dil[1:]
        dil = nxt
    return dil


def _erase_short_runs(vec, protect, run_max):
    """把一维墨迹里「长度 ≤ run_max 且未被 protect 覆盖」的游程抹白（线带相邻行的虚线余墨）"""
    ink = (vec < WHITE) & (~protect)
    if not ink.any():
        return
    padded = np.empty(len(vec) + 2, dtype=np.int8)
    padded[0] = 0
    padded[1:-1] = ink
    padded[-1] = 0
    d = np.diff(padded)
    for s, e in zip(np.flatnonzero(d == 1).tolist(), np.flatnonzero(d == -1).tolist()):
        if e - s <= run_max:
            vec[s:e] = 255


def _erase_band_h(out, y0, y1):
    """抹掉一条横线带：带内用上下邻行的较暗值内插；带上下 2 行的**短**残线段抹白"""
    h, w = out.shape
    keep = _span_keep(out, y0 - 3 if y0 >= 3 else None, y1 + 3 if y1 + 3 < h else None, 'h')
    for r in (y0 - 2, y0 - 1, y1 + 1, y1 + 2):  # 残线段（如虚线在相邻行的余墨）
        if 0 <= r < h and not (y0 <= r <= y1):
            _erase_short_runs(out[r], keep, REMNANT_RUN_MAX)
    above = out[y0 - 1] if y0 > 0 else None
    below = out[y1 + 1] if y1 + 1 < h else None
    if above is None and below is None:
        fill = np.full(w, 255, dtype=out.dtype)
    elif above is None:
        fill = below.copy()
    elif below is None:
        fill = above.copy()
    else:
        fill = np.minimum(above, below)
    fill = fill.copy()
    fill[~keep] = 255
    out[y0:y1 + 1, :] = fill


def _erase_band_v(out, x0, x1):
    """抹掉一条竖线带（同横线口径）"""
    h, w = out.shape
    keep = _span_keep(out, x0 - 3 if x0 >= 3 else None, x1 + 3 if x1 + 3 < w else None, 'v')
    for c in (x0 - 2, x0 - 1, x1 + 1, x1 + 2):
        if 0 <= c < w and not (x0 <= c <= x1):
            _erase_short_runs(out[:, c], keep, REMNANT_RUN_MAX)
    left = out[:, x0 - 1] if x0 > 0 else None
    right = out[:, x1 + 1] if x1 + 1 < w else None
    if left is None and right is None:
        fill = np.full(h, 255, dtype=out.dtype)
    elif left is None:
        fill = right.copy()
    elif right is None:
        fill = left.copy()
    else:
        fill = np.minimum(left, right)
    fill = fill.copy()
    fill[~keep] = 255
    out[:, x0:x1 + 1] = fill[:, None]


def erase_rules(gray, hr, vr):
    """抹掉线带像素（用邻行较暗值内插保住穿线处笔画）→ 新灰度数组"""
    out = gray.copy()
    for (y0, y1) in hr:
        _erase_band_h(out, y0, y1)
    for (x0, x1) in vr:
        _erase_band_v(out, x0, x1)
    return out


# ---------------------------------------------------------------- 连通域（游程并查集）

def label_components(mask):
    """4-邻域连通域标号（游程 + 并查集，速度足够处理 3M 像素图）。

    返回 (labels int32 数组, comps: [dict(label, area, y0, y1, x0, x1)])。
    """
    h, w = mask.shape
    labels = np.zeros((h, w), dtype=np.int32)
    parent = [0]

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def union(a, b):
        ra, rb = find(a), find(b)
        if ra != rb:
            if ra < rb:
                parent[rb] = ra
            else:
                parent[ra] = rb

    runs = []  # (y, s, e, label)
    prev = []  # [(s, e, label)] 上一行的游程
    next_label = 1
    for y in range(h):
        row = mask[y]
        if not row.any():
            prev = []
            continue
        padded = np.empty(w + 2, dtype=np.int8)
        padded[0] = 0
        padded[1:w + 1] = row
        padded[w + 1] = 0
        d = np.diff(padded)
        starts = np.flatnonzero(d == 1).tolist()
        ends = np.flatnonzero(d == -1).tolist()
        cur = []
        k = 0
        nprev = len(prev)
        for s, e in zip(starts, ends):  # 当前游程 [s, e)
            while k < nprev and prev[k][1] <= s:
                k += 1
            lab = 0
            j = k
            while j < nprev and prev[j][0] < e:
                pl = prev[j][2]
                if lab == 0:
                    lab = pl
                else:
                    union(lab, pl)
                j += 1
            if lab == 0:
                lab = next_label
                parent.append(lab)
                next_label += 1
            cur.append((s, e, lab))
            runs.append((y, s, e, lab))
        prev = cur

    comps = {}
    for (y, s, e, lab) in runs:
        root = find(lab)
        labels[y, s:e] = root
        c = comps.get(root)
        area = e - s
        if c is None:
            comps[root] = {'label': root, 'area': area, 'y0': y, 'y1': y, 'x0': s, 'x1': e - 1}
        else:
            c['area'] += area
            if y < c['y0']:
                c['y0'] = y
            if y > c['y1']:
                c['y1'] = y
            if s < c['x0']:
                c['x0'] = s
            if e - 1 > c['x1']:
                c['x1'] = e - 1
    return labels, list(comps.values())


def _box_gap(a, b):
    """两个包围盒之间的 Chebyshev 间距（重叠/相邻 = 0）"""
    dx = max(0, a['x0'] - b['x1'] - 1, b['x0'] - a['x1'] - 1)
    dy = max(0, a['y0'] - b['y1'] - 1, b['y0'] - a['y1'] - 1)
    return max(dx, dy)


# ---------------------------------------------------------------- 主流程

def analyze(im):
    """图的净边分析：返回 dict（清洗后的掩码 / 线带 / 噪点 / 建议裁剪框）"""
    gray = np.asarray(im.convert('L'))
    h, w = gray.shape
    ink = gray < INK
    hr, vr = find_rules(ink)
    mask = ink.copy()
    for (y0, y1) in hr:
        mask[y0:y1 + 1, :] = False
    for (x0, x1) in vr:
        mask[:, x0:x1 + 1] = False

    labels, comps = label_components(mask)
    big = [c for c in comps if c['area'] >= SPECK_AREA]
    specks = []
    for c in comps:
        if c['area'] >= SPECK_AREA:
            continue
        gap = min((_box_gap(c, b) for b in big), default=10 ** 9)
        if gap > SPECK_GAP:
            specks.append(dict(c, gap=gap))
    for c in specks:
        sub = labels[c['y0']:c['y1'] + 1, c['x0']:c['x1'] + 1] == c['label']
        mask[c['y0']:c['y1'] + 1, c['x0']:c['x1'] + 1][sub] = False

    ys, xs = np.nonzero(mask)
    bbox = None if len(ys) == 0 else (
        int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)

    # 原口径的包围盒（灰度 < WHITE 的任意像素）用于对照「旧白边」
    ys0, xs0 = np.nonzero(gray < WHITE)
    raw_box = None if len(ys0) == 0 else (
        int(xs0.min()), int(ys0.min()), int(xs0.max()) + 1, int(ys0.max()) + 1)

    return {
        'size': (w, h),
        'gray': gray,
        'rule_h': hr,
        'rule_v': vr,
        'specks': specks,
        'comps': len(comps),
        'bbox': bbox,
        'raw_bbox': raw_box,
    }


def margins_of(bbox, size):
    """内容盒 → 四边白边 dict(top, bottom, left, right)"""
    if bbox is None:
        return None
    w, h = size
    x0, y0, x1, y1 = bbox
    return {'top': y0, 'bottom': h - y1, 'left': x0, 'right': w - x1}


def trim(im, pad=PAD):
    """按清洗后的内容包围盒裁白边（并抹掉多余横/竖线）。

    返回 (裁剪后的 PIL.Image(L), info)；info 供审计 / 日志使用。
    """
    info = analyze(im)
    gray = info['gray']
    h, w = gray.shape
    hr, vr = info['rule_h'], info['rule_v']
    old_margins = margins_of(info['raw_bbox'], (w, h))
    bbox = info['bbox']
    base = {
        'size': (w, h), 'rule_h': hr, 'rule_v': vr,
        'specks': [{'area': c['area'], 'y0': c['y0'], 'y1': c['y1'],
                    'x0': c['x0'], 'x1': c['x1'], 'gap': c['gap']} for c in info['specks']],
        'bbox': bbox, 'old_margins': old_margins,
    }
    if bbox is None:
        base.update({'new_margins': None, 'changed': False, 'erased_rules': 0})
        return im.convert('L'), base

    out_gray = erase_rules(gray, hr, vr) if (hr or vr) else gray
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(w, bbox[2] + pad)
    y1 = min(h, bbox[3] + pad)
    cropped = Image.fromarray(out_gray[y0:y1, x0:x1])
    base.update({
        'box': (x0, y0, x1, y1),
        'new_margins': margins_of((bbox[0] - x0, bbox[1] - y0, bbox[2] - x0, bbox[3] - y0),
                                  cropped.size),
        'changed': (x0, y0, x1, y1) != (0, 0, w, h) or bool(hr or vr),
        'erased_rules': len(hr) + len(vr),
    })
    return cropped, base


# ---------------------------------------------------------------- 自测

def _selftest():
    """`python tools/chord_trim.py --selftest`：四种典型版面的判据自测（离线，不碰数据）"""
    def canvas(w=600, h=800):
        return np.full((h, w), 255, dtype=np.uint8)

    def block(g, x0, y0, x1, y1):
        g[y0:y1, x0:x1] = 0

    ok = True

    # 1) 噪点 + 页面级虚线（横贯整页、1px）+ 正文块 → 只裁到正文块，虚线抹掉
    g = canvas()
    block(g, 100, 150, 400, 600)
    g[5, 5] = 0  # 单像素脏点
    for x in range(0, 600, 30):  # 虚线：占满整页宽度
        g[700, x:x + 20] = 0
    for x in range(0, 600, 15):  # 页底实线
        g[790, x:x + 15] = 0
    im = Image.fromarray(g)
    out, info = trim(im)
    got = (out.size, info['rule_h'], [s['area'] for s in info['specks']])
    exp = ((400 - 100 + 48, 600 - 150 + 48), [(700, 700), (790, 790)], [1])
    if got != exp:
        ok = False
        print('[FAIL] case1', got, '!=', exp)
    else:
        print('[ok]   case1 噪点 + 页面级虚线/实线：裁到正文块，线已抹掉')

    # 2) 简谱下划线（覆盖率 50% 的短横线行，紧贴上方数字行）→ 不得当横线抹掉
    g = canvas()
    block(g, 100, 100, 500, 160)  # 数字行（实心块近似）
    for x in range(60, 540, 36):  # 下划线行：30px 段 + 6px 间隔
        g[500, x:x + 30] = 0
    im = Image.fromarray(g)
    _out, info = trim(im)
    if info['rule_h']:
        ok = False
        print('[FAIL] case2 简谱下划线被误判为横线', info['rule_h'])
    else:
        print('[ok]   case2 简谱下划线（覆盖率 50%）不误判')

    # 3) 小节线/结束线（贴右边界的短竖线）→ 不得当竖线抹掉
    g = canvas()
    block(g, 100, 150, 500, 600)
    g[200:400, 570:572] = 0  # 2px 竖线，贴右边界
    im = Image.fromarray(g)
    _out, info = trim(im)
    if info['rule_v'] or info['bbox'][2] < 572:
        ok = False
        print('[FAIL] case3 右侧小节线被误删/被裁掉', info['rule_v'], info['bbox'])
    else:
        print('[ok]   case3 贴边竖线（小节线）不误判、不被裁掉')

    # 4) 长连音线（带弧形端点的长横线，不与页边相接）→ 不误判
    g = canvas()
    block(g, 100, 150, 500, 600)
    g[300, 120:480] = 0
    g[300:310, 118:121] = 0
    g[300:310, 478:481] = 0
    im = Image.fromarray(g)
    _out, info = trim(im)
    if info['rule_h']:
        ok = False
        print('[FAIL] case4 连音线被误判为横线', info['rule_h'])
    else:
        print('[ok]   case4 连音线不误判')

    print('SELFTEST:', 'PASS' if ok else 'FAIL')
    return 0 if ok else 1


if __name__ == '__main__':
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == '--selftest':
        raise SystemExit(_selftest())
    print('usage: python tools/chord_trim.py --selftest')
