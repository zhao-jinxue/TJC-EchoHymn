#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""微信合集抓取 / 音频下载：赞美诗（四声部）（公众号 TJC-zms）

## 背景

`data/Hymn_Downloads` 里 9 首「云端无演唱录音」的诗歌只有 `鋼琴版`（178/255/268/274_b/
308/386/387；3/389 只有四部合唱版）。公众号 TJC-zms 的合集
「赞美诗（四声部）」（374 条：001…374）每篇正文带「<编号> 演唱 / 伴奏 / 第1~4声部」
六个音频，可作缺失 `人聲版` 的来源。

**2026-12-26 成果**：第 103 / 107 首的「演唱」已下载入库（`103_人聲版.mp3` / `107_人聲版.mp3`
+ DB 登记），缺口 11 → 9 首；合集内其余 5 首（178/255/268/274_b/308）**只有伴奏 + 4 个分声部、
无整曲演唱**，386/387/389 不在合集（只到 374）。

## 子命令

    python tools/wechat_album_fetch.py list
        → docs/knowledge/wechat_album_四声部/album_items.{json,csv}
          （专辑元信息 + 374 条：title / msgid / create_time / listen_id / url）

    python tools/wechat_album_fetch.py audio 103 107 ...
        → docs/knowledge/wechat_album_四声部/audio/<编号>.json
          （该篇正文 `<mp-common-mpaudio>` 音频的 name / mediaid / 时长 / 体积）

    python tools/wechat_album_fetch.py download 103 107 ... [--dry-run] [--force]
        → data/Hymn_Downloads/<目录>/<编号>_人聲版.mp3
          并刷新该目录 checksums.json（替换/新增该文件条目，按文件名排序）
          目标目录取自 data/tjc_hymn.db 的 audio_versions（同曲既有音频的所在目录）

## 口径（2026-12-26 实测）

* 专辑列表接口：`.../mp/appmsgalbum?__biz=<biz>&action=getalbum&album_id=<id>&f=json`，
  翻页用 `&count=10&begin_msgid=<上一页最后一条 msgid>&begin_itemidx=1&f=json`；
* 正文音频直链：`https://res.wx.qq.com/voice/getvoice?mediaid=<voice_encode_fileid>`
  （页面里只有 `/cgi-bin/readtemplate?t=tmpl/audio_tmpl...` 的播放器模板，不是音频）；
* 只取 `name` 含「演唱」的那一个（不是 `伴奏` / `第N声部`）；
* 落盘文件名 `<编号>_人聲版.mp3`（资源命名用繁体「人聲版」；微信源是 mp3）。
"""

import argparse
import csv
import datetime
import hashlib
import html as html_mod
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request

BIZ = 'MzI1NTQxNTkyOQ=='
ALBUM_ID = '4256476547089285126'
UA = ('Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 '
      'MicroMessenger/8.0.44 NetType/WIFI Language/zh_CN')

ALBUM_API = 'https://mp.weixin.qq.com/mp/appmsgalbum'
VOICE_API = 'https://res.wx.qq.com/voice/getvoice?mediaid=%s'

DEFAULT_DB = os.path.join('data', 'tjc_hymn.db')
DEFAULT_OUT = os.path.join('docs', 'knowledge', 'wechat_album_四声部')
MEDIA_ROOT = os.path.join('data', 'Hymn_Downloads')


def log(msg):
    print(msg)
    sys.stdout.flush()


def http_get(url, timeout=60, retry=3):
    """GET 取回字节（带移动端微信 UA，失败重试）。"""
    last = None
    for attempt in range(retry):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read()
        except Exception as exc:  # noqa: BLE001 - 网络错误统一重试
            last = exc
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError('请求失败 %s：%s' % (url, last))


def http_get_text(url, **kw):
    return http_get(url, **kw).decode('utf-8', errors='replace')


# ---------------------------------------------------------------- list


def fetch_album_items():
    """翻页抓取合集全部条目，返回 (base_info, items)。"""
    url = '%s?__biz=%s&action=getalbum&album_id=%s&f=json' % (
        ALBUM_API, BIZ, ALBUM_ID)
    data = json.loads(http_get_text(url))
    resp = data.get('getalbum_resp') or {}
    base_info = resp.get('base_info') or {}
    items, seen = [], set()

    def take(lst):
        for it in lst or []:
            key = (it.get('msgid'), it.get('itemidx'))
            if key in seen:
                continue
            seen.add(key)
            items.append(it)

    take(resp.get('article_list'))
    pages = 1
    while resp.get('continue_flag') == '1' and resp.get('article_list') and pages < 100:
        last = resp['article_list'][-1]
        url = ('%s?__biz=%s&action=getalbum&album_id=%s&count=10'
               '&begin_msgid=%s&begin_itemidx=%s&f=json'
               % (ALBUM_API, BIZ, ALBUM_ID, last['msgid'], last.get('itemidx', '1')))
        data = json.loads(http_get_text(url))
        resp = data.get('getalbum_resp') or {}
        take(resp.get('article_list'))
        pages += 1
        log('  page %d → %d 条' % (pages, len(items)))
    return base_info, items


def cmd_list(args):
    base_info, items = fetch_album_items()
    os.makedirs(args.out, exist_ok=True)

    payload = {
        'source': {
            'album_title': base_info.get('title'),
            'nickname': base_info.get('nickname'),
            'username': base_info.get('username'),
            'article_count': base_info.get('article_count'),
            'read_count': base_info.get('read_count'),
            'biz': BIZ,
            'album_id': ALBUM_ID,
        },
        'fetched_at': datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        'item_count': len(items),
        'items': [
            {
                'title': it.get('title'),
                'msgid': it.get('msgid'),
                'itemidx': it.get('itemidx'),
                'create_time': it.get('create_time'),
                'listen_id': it.get('listen_id'),
                'url': it.get('url'),
            }
            for it in items
        ],
    }
    json_path = os.path.join(args.out, 'album_items.json')
    with open(json_path, 'w', encoding='utf-8') as fh:
        json.dump(payload, fh, ensure_ascii=False, indent=2)

    csv_path = os.path.join(args.out, 'album_items.csv')
    with open(csv_path, 'w', encoding='utf-8-sig', newline='') as fh:
        w = csv.writer(fh)
        w.writerow(['序号', '标题', '发布时间', 'msgid', 'itemidx',
                    'listen_id', '链接'])
        for i, it in enumerate(items, 1):
            ts = it.get('create_time')
            try:
                dt = datetime.datetime.fromtimestamp(
                    int(ts)).strftime('%Y-%m-%d %H:%M:%S')
            except (TypeError, ValueError):
                dt = ''
            w.writerow([i, it.get('title'), dt, it.get('msgid'),
                        it.get('itemidx'), it.get('listen_id'), it.get('url')])

    log('专辑：%s（%s）  条目：%d / 声明 %s'
        % (base_info.get('title'), base_info.get('nickname'),
           len(items), base_info.get('article_count')))
    log('已写入 %s' % json_path)
    log('已写入 %s' % csv_path)
    return 0


# ---------------------------------------------------------------- audio


MPAUDIO_RE = re.compile(r'<mp-common-mpaudio\b[^>]*>', re.I)
ATTR_RE = re.compile(r'([a-zA-Z_:-]+)\s*=\s*"([^"]*)"')


def clean_name(raw):
    text = html_mod.unescape(raw or '')
    text = html_mod.unescape(text)
    return text.replace('&nbsp;', ' ').replace('\xa0', ' ').strip()


def parse_audio_elements(page_html):
    """解析正文里的 mp-common-mpaudio 元素（顺序即页面顺序）。"""
    out = []
    for tag in MPAUDIO_RE.findall(page_html):
        attrs = dict(ATTR_RE.findall(tag))
        fid = attrs.get('voice_encode_fileid')
        if not fid:
            continue
        out.append({
            'name': clean_name(attrs.get('name')),
            'voice_encode_fileid': fid,
            'media_url': VOICE_API % fid,
            'play_length_ms': int(attrs.get('play_length') or 0),
            'low_size_kb': float(attrs.get('low_size') or 0),
            'source_size_kb': float(attrs.get('source_size') or 0),
            'high_size_kb': float(attrs.get('high_size') or 0),
            'cover': attrs.get('cover'),
        })
    return out


def load_album_items(out_dir):
    path = os.path.join(out_dir, 'album_items.json')
    if not os.path.isfile(path):
        raise SystemExit('缺少 %s —— 先跑 list 子命令' % path)
    with open(path, 'r', encoding='utf-8') as fh:
        return json.load(fh)['items']


def _norm_title(text):
    return (text or '').strip().replace('(', '（').replace(')', '）')


# 库内 `274_b` 这类编号 ↔ 合集 `274（乙）（四声部）`
CN_ORDINAL = '甲乙丙丁戊己庚辛壬癸'


def candidate_titles(hymn_number):
    """编号 → 合集标题候选（含零填充 `003`、`274_b`→`274（乙）`）。"""
    num = str(hymn_number)
    cands = ['%s（四声部）' % num]
    if num.isdigit() and len(num) < 3:          # 001…099 带零填充
        cands.append('%03d（四声部）' % int(num))
    m = re.match(r'^(\d+)_([a-k])$', num)       # 274_b → 274（乙）
    if m:
        idx = ord(m.group(2)) - ord('a')
        if 0 <= idx < len(CN_ORDINAL):
            cands.append('%s（%s）（四声部）' % (m.group(1), CN_ORDINAL[idx]))
    return cands


def find_item(items, hymn_number):
    """按编号找合集条目：标题形如 `103（四声部）` / `003（四声部）`。"""
    targets = candidate_titles(hymn_number)
    for target in targets:
        for it in items:
            if (it.get('title') or '').strip() == target:
                return it
    for target in targets:  # 兜底：半角括号 / 尾部空白
        for it in items:
            if _norm_title(it.get('title')) == target:
                return it
    return None


def fetch_audio_for(hymn_number, items, out_dir, save=True):
    item = find_item(items, hymn_number)
    if not item:
        raise SystemExit('合集里找不到编号 %s（四声部）' % hymn_number)
    page = http_get_text(item['url'], timeout=90)
    audios = parse_audio_elements(page)
    payload = {
        'hymn_number': hymn_number,
        'title': item.get('title'),
        'msgid': item.get('msgid'),
        'url': item.get('url'),
        'fetched_at': datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        'audios': audios,
    }
    if save:
        audio_dir = os.path.join(out_dir, 'audio')
        os.makedirs(audio_dir, exist_ok=True)
        path = os.path.join(audio_dir, '%s.json' % hymn_number)
        with open(path, 'w', encoding='utf-8') as fh:
            json.dump(payload, fh, ensure_ascii=False, indent=2)
        log('  %s → %s（%d 个音频）' % (hymn_number, path, len(audios)))
    return payload


def cmd_audio(args):
    items = load_album_items(args.out)
    rc = 0
    for num in args.numbers:
        try:
            payload = fetch_audio_for(num, items, args.out)
        except SystemExit as exc:
            log('  [跳过] %s' % exc)
            rc = 1
            continue
        for a in payload['audios']:
            log('    %-12s %s  %sms  %s'
                % (a['name'], a['voice_encode_fileid'], a['play_length_ms'],
                   a['media_url']))
    return rc


# ---------------------------------------------------------------- download


def db_media_dir(db_path, hymn_number):
    """从 DB 的 audio_versions 取该首的素材目录名。"""
    con = sqlite3.connect(db_path)
    try:
        row = con.execute(
            'SELECT audio_versions FROM tjc_hymn WHERE hymn_number = ?',
            (hymn_number,)).fetchone()
    finally:
        con.close()
    if not row or not row[0]:
        raise SystemExit('DB 里没有第 %s 首的音频记录' % hymn_number)
    versions = json.loads(row[0])
    for rel in versions.values():
        parts = str(rel).replace('\\', '/').split('/')
        if len(parts) >= 2:
            return parts[-2]
    raise SystemExit('无法从 audio_versions 推出第 %s 首的目录' % hymn_number)


def sha256_file(path, chunk=1 << 20):
    digest = hashlib.sha256()
    with open(path, 'rb') as fh:
        while True:
            block = fh.read(chunk)
            if not block:
                break
            digest.update(block)
    return digest.hexdigest()


def update_checksums(dir_path, filename, sha256):
    """把 (filename, sha256) 写入/替换该目录 checksums.json（按文件名排序）。"""
    path = os.path.join(dir_path, 'checksums.json')
    entries = {}
    if os.path.isfile(path):
        try:
            with open(path, 'r', encoding='utf-8') as fh:
                data = json.load(fh)
            if isinstance(data, list):
                entries = {str(it['file']): str(it['sha256'])
                           for it in data if it.get('file') and it.get('sha256')}
        except (OSError, ValueError, KeyError):
            entries = {}
    entries[filename] = sha256
    out = [{'file': k, 'sha256': v} for k, v in sorted(entries.items())]
    with open(path, 'w', encoding='utf-8') as fh:
        json.dump(out, fh, ensure_ascii=False, indent=2)
    return path


def pick_sing_audio(audios, keyword='演唱'):
    """按关键词挑音频（默认「演唱」；`--pick 伴奏` 取伴奏轨）。"""
    for a in audios:
        if keyword in (a.get('name') or ''):
            return a
    return None


# `--pick 演唱` → `_人聲版`；`--pick 伴奏` → `_鋼琴版`（2026-12-27：249 的伴奏即钢琴音源）
PICK_SUFFIX = {'演唱': '人聲版', '伴奏': '鋼琴版'}


def cmd_download(args):
    items = load_album_items(args.out)
    keyword = args.pick
    suffix = args.suffix or PICK_SUFFIX.get(keyword)
    if not suffix:
        log('未知 --pick「%s」，请用 --suffix 指定落盘版本名' % keyword)
        return 2
    rc = 0
    for num in args.numbers:
        log('== 第 %s 首（取「%s」→ _%s）' % (num, keyword, suffix))
        try:
            payload = fetch_audio_for(num, items, args.out)
            audio = pick_sing_audio(payload['audios'], keyword)
            if not audio:
                log('  [跳过] 页面里没有「%s」音频，只有：%s'
                    % (keyword, [a['name'] for a in payload['audios']]))
                rc = 1
                continue
            dir_name = db_media_dir(args.db, num)
            dir_path = os.path.join(MEDIA_ROOT, dir_name)
            if not os.path.isdir(dir_path):
                log('  [跳过] 目录不存在：%s' % dir_path)
                rc = 1
                continue
            filename = '%s_%s.mp3' % (num, suffix)
            target = os.path.join(dir_path, filename)
            if os.path.isfile(target) and not args.force:
                log('  [已存在] %s（加 --force 覆盖）' % target)
                continue
            log('  → %s（%s，%d ms，≈%.1f KB）'
                % (target, audio['name'], audio['play_length_ms'],
                   audio['low_size_kb']))
            if args.dry_run:
                log('  [dry-run] 不下载、不改 checksums')
                continue
            blob = http_get(audio['media_url'], timeout=180)
            with open(target, 'wb') as fh:
                fh.write(blob)
            sha = sha256_file(target)
            update_checksums(dir_path, filename, sha)
            log('  [OK] %d 字节，sha256=%s…，checksums.json 已更新'
                % (len(blob), sha[:16]))
        except SystemExit as exc:
            log('  [跳过] %s' % exc)
            rc = 1
        except Exception as exc:  # noqa: BLE001
            log('  [失败] %s: %s' % (type(exc).__name__, exc))
            rc = 1
    return rc


# ---------------------------------------------------------------- main


def main():
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    parser = argparse.ArgumentParser(description='微信合集抓取 / 音频下载')
    parser.add_argument('--out', default=DEFAULT_OUT,
                        help='存档目录（默认 %s）' % DEFAULT_OUT)
    parser.add_argument('--db', default=DEFAULT_DB,
                        help='诗歌库（默认 %s）' % DEFAULT_DB)
    sub = parser.add_subparsers(dest='cmd')

    p_list = sub.add_parser('list', help='抓取合集全部条目 → album_items.json/csv')
    p_list.set_defaults(func=cmd_list)

    p_audio = sub.add_parser('audio', help='抓指定编号的音频清单（不下载）')
    p_audio.add_argument('numbers', nargs='+')
    p_audio.set_defaults(func=cmd_audio)

    p_dl = sub.add_parser('download', help='下载「演唱」音频到素材目录并刷新 checksums')
    p_dl.add_argument('numbers', nargs='+')
    p_dl.add_argument('--pick', default='演唱',
                      help='音频名关键词（默认「演唱」→ _人聲版；「伴奏」→ _鋼琴版）')
    p_dl.add_argument('--suffix', default=None,
                      help='落盘版本名（默认按 --pick 映射；未知关键词时须给）')
    p_dl.add_argument('--dry-run', action='store_true', help='只打印，不落盘')
    p_dl.add_argument('--force', action='store_true', help='已存在也覆盖')
    p_dl.set_defaults(func=cmd_download)

    args = parser.parse_args()
    if not getattr(args, 'func', None):
        parser.print_help()
        return 2
    return args.func(args) or 0


if __name__ == '__main__':
    sys.exit(main())
