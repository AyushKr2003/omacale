#!/usr/bin/env python3
# Omacale lyrics helper — fetches word- or line-synced lyrics and prints one
# JSON object, or {} when nothing is found. Omarchy has no lyrics service.
# Allowed hosts: lyrics-api.boidu.dev, lyricsplus.prjktla.my.id,
# lyricsplus.binimum.org, lrclib.net.
# usage: lyrics.py <auto|lrclib> <artist> <title> [album] [duration-seconds]

import difflib
import hashlib
import json
import os
import re
import statistics
import sys
import tempfile
import threading
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

MAX_RESPONSE_BYTES = 2 * 1024 * 1024
MAX_CACHE_FILES = 200
CACHE_VERSION = "2"
REQUEST_TIMEOUT = 8
LRCLIB_VERIFY_TIMEOUT = 4.0
DURATION_TOLERANCE = 3.0
SHIFT_THRESHOLD = 0.7
MAX_DURATION_SECS = 2147483647

USER_AGENT = "omacale (Omarchy shell; https://github.com/caelestia-dots/shell design)"
LYRICSPLUS_MIRRORS = (
    "https://lyricsplus.prjktla.my.id/v2/lyrics/get",
    "https://lyricsplus.binimum.org/v2/lyrics/get",
)

_TOPIC_RE = re.compile(r"\s*-\s*Topic$", re.IGNORECASE)
_ARTIST_SEP_RE = re.compile(
    r"\s*(?:,|&|feat\.?|ft\.?|\sx\s|\sfeaturing\s)\s*", re.IGNORECASE
)
_TITLE_NOISE_RE = re.compile(
    r"\s*[\(\[]"
    r"(?:official\s*(?:music\s*)?(?:video|audio|visualizer|lyric\s*video)"
    r"|lyric\s*video|lyrics?|audio|hd|4k|explicit)"
    r"[\)\]]",
    re.IGNORECASE,
)
_LRC_TIME_RE = re.compile(r"^\[(\d+):(\d+(?:\.\d+)?)\](.*)$")
_LRC_GOOD_RE = re.compile(r"^\[[0-9]+:[0-9]+", re.MULTILINE)


def clean_artist_query(artist):
    return _TOPIC_RE.sub("", (artist or "").strip()).strip()


def primary_artist_query(artist):
    cleaned = clean_artist_query(artist)
    m = _ARTIST_SEP_RE.search(cleaned)
    if m and m.start() > 0:
        return cleaned[: m.start()].strip()
    return cleaned


def clean_title_query(title):
    return _TITLE_NOISE_RE.sub("", (title or "").strip()).strip()


def parse_ttml_time(raw):
    s = (raw or "").strip()
    if not s:
        return -1.0
    try:
        if s.endswith("ms"):
            return float(s[:-2]) / 1000.0
        if s.endswith("s"):
            return float(s[:-1])
        parts = s.split(":")
        if len(parts) == 1:
            return float(parts[0])
        if len(parts) == 2:
            return float(parts[0]) * 60.0 + float(parts[1])
        if len(parts) == 3:
            return float(parts[0]) * 3600.0 + float(parts[1]) * 60.0 + float(parts[2])
    except ValueError:
        return -1.0
    return -1.0


def join_syllables_text(syls):
    parts = []
    n = len(syls)
    for i, s in enumerate(syls):
        parts.append(s["text"])
        if s.get("trailingSpace") and i + 1 < n:
            parts.append(" ")
    return "".join(parts).strip()


def strip_outer_parens(bg):
    if not bg:
        return
    if bg[0]["text"].startswith("("):
        bg[0]["text"] = bg[0]["text"][1:]
    if bg[-1]["text"].endswith(")"):
        bg[-1]["text"] = bg[-1]["text"][:-1]
    while bg and not bg[0]["text"].strip():
        bg.pop(0)
    while bg and not bg[-1]["text"].strip():
        bg.pop()


def _make_line(time, end_time, text, words=None, bg_text="", bg_words=None,
               translation="", romanization="", agent=""):
    return {
        "time": time,
        "endTime": end_time,
        "text": text,
        "words": words if words is not None else [],
        "bgText": bg_text,
        "bgWords": bg_words if bg_words is not None else [],
        "translation": translation,
        "romanization": romanization,
        "agent": agent,
    }


def _finalize_lines(lines, duration=0.0):
    lines.sort(key=lambda l: l["time"])
    n = len(lines)
    for i, cur in enumerate(lines):
        if cur["words"]:
            max_word_end = max(w["end"] for w in cur["words"])
            if cur["endTime"] <= cur["time"] and max_word_end > cur["time"]:
                cur["endTime"] = max_word_end
        if cur["endTime"] <= cur["time"]:
            if i + 1 < n:
                cur["endTime"] = lines[i + 1]["time"]
            elif 0.0 < duration < 86400.0 and duration > cur["time"]:
                cur["endTime"] = duration
            else:
                cur["endTime"] = cur["time"] + 5.0
    return lines


def _has_word_sync(lines):
    return any(bool(l.get("words")) for l in lines)


def _local_name(tag):
    if not isinstance(tag, str):
        return ""
    if "}" in tag:
        return tag.rsplit("}", 1)[1]
    return tag


def _attr_value(attrib, name):
    if name in attrib:
        return attrib[name]
    suffix = "}" + name
    colon = ":" + name
    for k, v in attrib.items():
        if k.endswith(suffix) or k.endswith(colon):
            return v
    return ""


def _add_trailing_space(target):
    if target:
        target[-1]["trailingSpace"] = True


def _add_syllable(target, start, end, raw_text):
    trail = raw_text.endswith(" ") or raw_text.endswith("\t")
    clean = raw_text.strip()
    if not clean:
        if trail:
            _add_trailing_space(target)
        return
    target.append({
        "start": start,
        "end": max(start + 0.04, end),
        "text": clean,
        "trailingSpace": trail,
    })


def _is_unsafe_xml(data):
    low = data.lower()
    return "<!doctype" in low or "<!entity" in low


def parse_ttml(xml_data):
    if not xml_data:
        return []
    if isinstance(xml_data, bytes):
        if len(xml_data) > MAX_RESPONSE_BYTES:
            return []
        try:
            xml_str = xml_data.decode("utf-8", errors="replace")
        except Exception:
            return []
    else:
        xml_str = str(xml_data)
        if len(xml_str.encode("utf-8")) > MAX_RESPONSE_BYTES:
            return []

    # Refuse DTD/entity declarations before invoking any XML parser.
    if _is_unsafe_xml(xml_str):
        return []

    try:
        root = ET.fromstring(xml_str)
    except ET.ParseError:
        return []

    translations_by_key = {}
    translits_by_key = {}

    def collect_meta(elem, in_trans, in_roman):
        name = _local_name(elem.tag)
        if name == "translations":
            in_trans = True
        elif name == "transliterations":
            in_roman = True
        elif (in_trans or in_roman) and name == "text":
            for_key = _attr_value(elem.attrib, "for")
            if for_key:
                txt = "".join(elem.itertext()).strip()
                if txt:
                    if in_trans:
                        translations_by_key[for_key] = txt
                    else:
                        translits_by_key[for_key] = txt
            return
        for child in elem:
            collect_meta(child, in_trans, in_roman)

    collect_meta(root, False, False)

    result = []

    def walk_p_children(elem, cur, bg_depth, trans_depth, roman_depth, plain_parts,
                        inline_trans, inline_roman, in_span):
        if elem.text:
            txt = elem.text
            if in_span:
                if trans_depth > 0:
                    inline_trans.append(txt)
                elif roman_depth > 0:
                    inline_roman.append(txt)
                elif txt.strip() == "":
                    target = cur["bgWords"] if bg_depth > 0 else cur["words"]
                    _add_trailing_space(target)
            else:
                if txt.strip() == "":
                    _add_trailing_space(cur["words"])
                else:
                    plain_parts.append(txt)

        for child in elem:
            cname = _local_name(child.tag)
            if cname == "span":
                role = _attr_value(child.attrib, "role")
                s_begin = parse_ttml_time(_attr_value(child.attrib, "begin"))
                s_end = parse_ttml_time(_attr_value(child.attrib, "end"))
                is_bg = role == "x-bg"
                is_trans = role == "x-translation"
                is_roman = role == "x-roman"
                is_timed = s_begin >= 0.0 and not is_trans and not is_roman
                if s_end < s_begin:
                    s_end = s_begin + 0.4

                nbg = bg_depth + (1 if is_bg else 0)
                ntr = trans_depth + (1 if is_trans else 0)
                nrm = roman_depth + (1 if is_roman else 0)

                if is_timed:
                    # Capture leaf or nested text inside a timed span.
                    raw = "".join(child.itertext())
                    target = cur["bgWords"] if nbg > 0 else cur["words"]
                    _add_syllable(target, s_begin, s_end, raw)
                else:
                    walk_p_children(child, cur, nbg, ntr, nrm, plain_parts,
                                    inline_trans, inline_roman, True)
            else:
                walk_p_children(child, cur, bg_depth, trans_depth, roman_depth,
                                plain_parts, inline_trans, inline_roman, in_span)

            if child.tail:
                tail = child.tail
                if in_span:
                    if trans_depth > 0:
                        inline_trans.append(tail)
                    elif roman_depth > 0:
                        inline_roman.append(tail)
                    elif tail.strip() == "":
                        target = cur["bgWords"] if bg_depth > 0 else cur["words"]
                        _add_trailing_space(target)
                else:
                    if tail.strip() == "":
                        _add_trailing_space(cur["words"])
                    else:
                        plain_parts.append(tail)

    for elem in root.iter():
        if _local_name(elem.tag) != "p":
            continue
        p_begin = parse_ttml_time(_attr_value(elem.attrib, "begin"))
        p_end = parse_ttml_time(_attr_value(elem.attrib, "end"))
        t = p_begin if p_begin >= 0.0 else 0.0
        end_t = p_end if p_end >= 0.0 else t
        agent = _attr_value(elem.attrib, "agent")
        line_key = _attr_value(elem.attrib, "key")

        cur = _make_line(t, end_t, "", agent=agent)
        plain_parts = []
        inline_trans = []
        inline_roman = []

        walk_p_children(elem, cur, 0, 0, 0, plain_parts, inline_trans, inline_roman, False)

        strip_outer_parens(cur["bgWords"])
        cur["bgText"] = join_syllables_text(cur["bgWords"])
        if cur["words"]:
            cur["text"] = join_syllables_text(cur["words"])
        else:
            cur["text"] = "".join(plain_parts).strip()

        it = "".join(inline_trans).strip()
        ir = "".join(inline_roman).strip()
        cur["translation"] = it if it else translations_by_key.get(line_key, "")
        cur["romanization"] = ir if ir else translits_by_key.get(line_key, "")

        if cur["text"] or cur["bgText"]:
            result.append(cur)

    for l in result:
        if l["endTime"] <= l["time"] and l["words"]:
            l["endTime"] = l["words"][-1]["end"]

    result.sort(key=lambda l: l["time"])
    return result


def parse_lyricsplus_json(raw):
    if not raw:
        return [], {}
    try:
        doc = json.loads(raw)
    except (ValueError, TypeError):
        return [], {}
    if not isinstance(doc, dict):
        return [], {}

    meta = doc.get("metadata") if isinstance(doc.get("metadata"), dict) else {}
    arr = doc.get("lyrics")
    if not isinstance(arr, list):
        return [], meta

    result = []
    for o in arr:
        if not isinstance(o, dict):
            continue
        t = float(o.get("time") or 0.0) / 1000.0
        dur = float(o.get("duration") or 0.0) / 1000.0
        elem = o.get("element") if isinstance(o.get("element"), dict) else {}
        line_is_bg = bool(elem.get("isBackground", False))

        words = []
        bg_words = []
        syl_arr = o.get("syllabus")
        if isinstance(syl_arr, list):
            for so in syl_arr:
                if not isinstance(so, dict):
                    continue
                st = float(so.get("time") or 0.0) / 1000.0
                sd = float(so.get("duration") or 0.0) / 1000.0
                s_raw = str(so.get("text") or "")
                is_bg = line_is_bg or bool(so.get("isBackground", False))
                target = bg_words if is_bg else words
                _add_syllable(target, st, st + max(0.04, sd), s_raw)

        strip_outer_parens(bg_words)
        bg_text = join_syllables_text(bg_words)
        if words:
            text = join_syllables_text(words)
        elif bg_words:
            # Pure background-vocal lines should not duplicate as plain main text.
            text = ""
        else:
            text = str(o.get("text") or "").strip()

        if text or bg_text:
            result.append(_make_line(
                t,
                t + max(0.1, dur),
                text,
                words=words,
                bg_text=bg_text,
                bg_words=bg_words,
                translation=str(o.get("translation") or "").strip(),
                romanization=str(o.get("transliteration") or "").strip(),
                agent=str(elem.get("singer") or ""),
            ))

    result.sort(key=lambda l: l["time"])
    return result, meta


def is_good_lrc(lrc):
    return bool(lrc) and len(_LRC_GOOD_RE.findall(lrc)) >= 6


def parse_lrc(lrc):
    lines = []
    if not lrc:
        return lines
    for raw in lrc.split("\n"):
        m = _LRC_TIME_RE.match(raw)
        if not m:
            continue
        t = int(m.group(1)) * 60 + float(m.group(2))
        lines.append(_make_line(t, 0.0, m.group(3).strip()))
    return lines


def _http_get(url, headers):
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT) as resp:
            data = resp.read(MAX_RESPONSE_BYTES + 1)
            if len(data) > MAX_RESPONSE_BYTES:
                return 0, None
            return resp.status, data
    except urllib.error.HTTPError as e:
        return e.code, None
    except Exception:
        return 0, None


def _json_headers():
    return {"User-Agent": USER_AGENT, "Accept": "application/json"}


def fetch_boidu(artist, title, album="", duration=0.0, _artist_override=None, _is_retry=False):
    c_title = clean_title_query(title)
    c_artist = _artist_override if _artist_override is not None else clean_artist_query(artist)
    params = {"s": c_title, "a": c_artist}
    if album:
        params["al"] = album
    if 0.0 < duration < MAX_DURATION_SECS:
        params["d"] = str(round(duration))

    url = "https://lyrics-api.boidu.dev/getLyrics?" + urllib.parse.urlencode(params)
    status, data = _http_get(url, _json_headers())

    def retry():
        primary = primary_artist_query(c_artist)
        if not _is_retry and primary and primary.lower() != c_artist.lower():
            return fetch_boidu(artist, title, album, duration, _artist_override=primary, _is_retry=True)
        return None

    if status != 200 or not data:
        return retry()

    try:
        doc = json.loads(data)
    except ValueError:
        return retry()

    ttml = doc.get("ttml") if isinstance(doc, dict) else ""
    if not isinstance(ttml, str) or not ttml:
        return retry()

    lines = parse_ttml(ttml)
    if not lines:
        return retry()

    _finalize_lines(lines, duration)
    return {
        "provider": "boidu",
        "sync": "word" if _has_word_sync(lines) else "line",
        "match": {"title": title, "artist": artist, "album": album},
        "lines": lines,
    }


def fetch_lyricsplus(artist, title, album="", duration=0.0, _mirror_idx=0,
                     _artist_override=None, _is_retry=False):
    if _mirror_idx < 0 or _mirror_idx >= len(LYRICSPLUS_MIRRORS):
        return None

    c_title = clean_title_query(title)
    c_artist = _artist_override if _artist_override is not None else clean_artist_query(artist)
    params = {"title": c_title, "artist": c_artist}
    if album:
        params["album"] = album
    if 0.0 < duration < MAX_DURATION_SECS:
        params["duration"] = str(round(duration))
    params["source"] = "apple,lyricsplus,musixmatch,spotify"

    url = LYRICSPLUS_MIRRORS[_mirror_idx] + "?" + urllib.parse.urlencode(params)
    status, data = _http_get(url, _json_headers())

    def retry_primary():
        primary = primary_artist_query(c_artist)
        if not _is_retry and primary and primary.lower() != c_artist.lower():
            return fetch_lyricsplus(artist, title, album, duration, _mirror_idx,
                                    _artist_override=primary, _is_retry=True)
        return None

    if status != 200 or not data:
        if status == 404:
            return retry_primary()
        if _mirror_idx + 1 < len(LYRICSPLUS_MIRRORS):
            return fetch_lyricsplus(artist, title, album, duration, _mirror_idx + 1,
                                    _artist_override=c_artist, _is_retry=_is_retry)
        return None

    lines, meta = parse_lyricsplus_json(data)
    if not lines:
        return retry_primary()

    _finalize_lines(lines, duration)
    match_title = str(meta.get("title") or title) if isinstance(meta, dict) else title
    match_artist = str(meta.get("artist") or artist) if isinstance(meta, dict) else artist
    match_album = str(meta.get("album") or album) if isinstance(meta, dict) else album
    return {
        "provider": "lyricsplus",
        "sync": "word" if _has_word_sync(lines) else "line",
        "match": {"title": match_title, "artist": match_artist, "album": match_album},
        "lines": lines,
    }


def _clean_match_field(val):
    return re.sub(r"[\t\n]", " ", str(val or ""))


def _rec_duration(rec):
    if not isinstance(rec, dict):
        return 0.0
    try:
        d = float(rec.get("duration") or 0.0)
        return d if 0.0 < d < float("inf") else 0.0
    except (ValueError, TypeError):
        return 0.0


def _norm_lyric_text(text):
    return "".join(ch for ch in str(text or "").casefold() if ch.isalnum())


def align_to_reference(lines, ref_lines):
    src = [(float(l.get("time") or 0.0), _norm_lyric_text(l.get("text"))) for l in (lines or [])]
    src = [(t, s) for t, s in src if s]
    ref = [(float(l.get("time") or 0.0), _norm_lyric_text(l.get("text"))) for l in (ref_lines or [])]
    ref = [(t, s) for t, s in ref if s]
    shorter = min(len(src), len(ref))
    if shorter < 4:
        return None

    src_texts = [s for _, s in src]
    ref_texts = [s for _, s in ref]
    offsets = []
    sm = difflib.SequenceMatcher(None, src_texts, ref_texts, autojunk=False)
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            for i, j in zip(range(i1, i2), range(j1, j2)):
                offsets.append(ref[j][0] - src[i][0])
        elif tag == "replace":
            # Sources split lines differently; accept a prefix match at the same place.
            for i, j in zip(range(i1, i2), range(j1, j2)):
                a, b = src_texts[i], ref_texts[j]
                if a.startswith(b) or b.startswith(a):
                    offsets.append(ref[j][0] - src[i][0])

    if len(offsets) < 4 or len(offsets) < 0.25 * shorter:
        return None

    med = float(statistics.median(offsets))
    within = sum(1 for o in offsets if abs(o - med) <= 1.0)
    if within >= 0.8 * len(offsets):
        return med
    return False


def _shift_words(words, off):
    if not words:
        return []
    return [
        {
            **w,
            "start": max(0.0, float(w.get("start") or 0.0) + off),
            "end": max(0.0, float(w.get("end") or 0.0) + off),
        }
        for w in words
    ]


def shift_lines(lines, off):
    out = []
    for l in lines or []:
        raw_end = float(l.get("endTime") or 0.0)
        nl = dict(l)
        nl["time"] = max(0.0, float(l.get("time") or 0.0) + off)
        # Keep 0 as unknown endTime rather than shifting it into a fake duration.
        nl["endTime"] = max(0.0, raw_end + off) if raw_end != 0.0 else 0.0
        nl["words"] = _shift_words(l.get("words"), off)
        nl["bgWords"] = _shift_words(l.get("bgWords"), off)
        out.append(nl)
    return out


def fetch_lrclib(artist, title, album="", duration=0.0):
    headers = {"User-Agent": USER_AGENT}
    params = {"artist_name": artist, "track_name": title}
    if album:
        params["album_name"] = album
    if duration > 0:
        params["duration"] = str(round(duration))

    rec = None
    synced = ""
    status, data = _http_get("https://lrclib.net/api/get?" + urllib.parse.urlencode(params), headers)
    if status == 200 and data:
        try:
            obj = json.loads(data)
            if isinstance(obj, dict):
                s = obj.get("syncedLyrics") or ""
                if isinstance(s, str) and is_good_lrc(s):
                    rec = obj
                    synced = s
        except ValueError:
            pass

    # /api/get can return another cut (e.g. album vs music video); search for a closer match.
    rec_far = rec is not None and duration > 0 and abs(_rec_duration(rec) - duration) > DURATION_TOLERANCE
    if not rec or rec_far:
        search_params = {"artist_name": artist, "track_name": title}
        status, data = _http_get(
            "https://lrclib.net/api/search?" + urllib.parse.urlencode(search_params), headers
        )
        if status == 200 and data:
            try:
                arr = json.loads(data)
                if isinstance(arr, list):
                    good = [
                        item for item in arr
                        if isinstance(item, dict)
                        and isinstance(item.get("syncedLyrics"), str)
                        and is_good_lrc(item["syncedLyrics"])
                    ]
                    if good:
                        if duration > 0:
                            good.sort(key=lambda item: abs(_rec_duration(item) - duration))
                        best = good[0]
                        if not rec or abs(_rec_duration(best) - duration) < abs(_rec_duration(rec) - duration):
                            rec = best
                            synced = rec["syncedLyrics"]
            except ValueError:
                pass

    if not rec or not is_good_lrc(synced):
        return None

    lines = parse_lrc(synced)
    if not lines:
        return None

    return {
        "provider": "lrclib",
        "sync": "line",
        "duration": _rec_duration(rec),
        "match": {
            "title": _clean_match_field(rec.get("trackName")),
            "artist": _clean_match_field(rec.get("artistName")),
            "album": _clean_match_field(rec.get("albumName")),
        },
        "lines": lines,
    }


def _cache_dir():
    base = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return os.path.join(base, "omacale", "lyrics")


def _cache_path(backend, artist, title, album, dur_arg):
    # Version the key so entries cached before reference alignment aren't reused.
    digest = hashlib.sha256(
        "\x00".join((CACHE_VERSION, backend, artist, title, album, dur_arg)).encode("utf-8")
    ).hexdigest()
    return os.path.join(_cache_dir(), digest + ".json")


def _read_cache(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            obj = json.load(f)
        if isinstance(obj, dict) and obj.get("lines"):
            return obj
    except Exception:
        pass
    return None


def _prune_cache(cdir):
    try:
        entries = []
        with os.scandir(cdir) as it:
            for e in it:
                if e.name.endswith(".json") and e.is_file():
                    entries.append((e.stat().st_mtime, e.path))
        if len(entries) <= MAX_CACHE_FILES:
            return
        entries.sort(key=lambda pair: pair[0])
        for _, p in entries[: len(entries) - MAX_CACHE_FILES]:
            try:
                os.unlink(p)
            except OSError:
                pass
    except OSError:
        pass


def _write_cache(path, obj):
    if not obj or not obj.get("lines"):
        return
    cdir = os.path.dirname(path)
    tmp_path = None
    try:
        os.makedirs(cdir, exist_ok=True)
        fd, tmp_path = tempfile.mkstemp(dir=cdir, prefix=".tmp-", suffix=".json")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, separators=(",", ":"))
        os.replace(tmp_path, path)
        tmp_path = None
        _prune_cache(cdir)
    except OSError:
        if tmp_path:
            try:
                os.unlink(tmp_path)
            except OSError:
                pass


def _guarded(fetch, *args):
    # A reply in a shape nobody expected is no lyrics, not a crash that also
    # loses the other provider's answer.
    try:
        return fetch(*args)
    except Exception:
        return None


def fetch_auto(artist, title, album="", duration=0.0):
    # Daemon threads: a slow LyricsPlus or hung lrclib shouldn't stall forever.
    results = {}

    def ask(name, fetch):
        results[name] = _guarded(fetch, artist, title, album, duration)

    t_boidu = threading.Thread(target=ask, args=("boidu", fetch_boidu), daemon=True)
    t_lp = threading.Thread(target=ask, args=("lyricsplus", fetch_lyricsplus), daemon=True)
    t_lrc = threading.Thread(target=ask, args=("lrclib", fetch_lrclib), daemon=True)
    for t in (t_boidu, t_lp, t_lrc):
        t.start()

    lrc_waited = False

    def verify_word(res):
        nonlocal lrc_waited
        if not (duration > 0):
            return res
        if not lrc_waited:
            lrc_waited = True
            t_lrc.join(LRCLIB_VERIFY_TIMEOUT)
        if t_lrc.is_alive():
            # Mark unverified so main() skips caching until lrclib can check it.
            return {**res, "unverified": True}
        res_lrc = results.get("lrclib")
        lrc_dur = _rec_duration(res_lrc)
        if not res_lrc or lrc_dur <= 0 or abs(lrc_dur - duration) > DURATION_TOLERANCE:
            return res
        off = align_to_reference(res.get("lines"), res_lrc.get("lines"))
        if off is None:
            return res
        if off is False:
            return False
        if abs(off) >= SHIFT_THRESHOLD:
            return {**res, "lines": shift_lines(res.get("lines"), off)}
        return res

    t_boidu.join()
    res_boidu = results.get("boidu")
    if res_boidu and res_boidu.get("sync") == "word":
        checked = verify_word(res_boidu)
        if checked is not False:
            return checked

    t_lp.join()
    res_lp = results.get("lyricsplus")
    if res_lp and res_lp.get("sync") == "word":
        checked = verify_word(res_lp)
        if checked is not False:
            return checked
        return results.get("lrclib")

    # boidu was a different cut and lyricsplus had no word-synced alternative.
    if res_boidu and res_boidu.get("sync") == "word":
        return results.get("lrclib")

    t_lrc.join()
    res_lrc = results.get("lrclib")
    if res_lrc:
        return res_lrc
    if res_boidu:
        return res_boidu
    if res_lp:
        return res_lp
    return None


def main(argv=None):
    args = sys.argv[1:] if argv is None else argv
    backend = args[0] if len(args) > 0 else "auto"
    if backend not in ("auto", "lrclib"):
        backend = "auto"
    artist = args[1] if len(args) > 1 else ""
    title = args[2] if len(args) > 2 else ""
    album = args[3] if len(args) > 3 else ""
    dur_arg = args[4] if len(args) > 4 else ""
    try:
        duration = float(dur_arg) if dur_arg else 0.0
    except ValueError:
        duration = 0.0
    if not (duration > 0):
        duration = 0.0

    if not title:
        sys.stdout.write("{}\n")
        return 0

    cpath = _cache_path(backend, artist, title, album, dur_arg)
    cached = _read_cache(cpath)
    if cached:
        json.dump(cached, sys.stdout, ensure_ascii=False, separators=(",", ":"))
        sys.stdout.write("\n")
        return 0

    if backend == "lrclib":
        result = fetch_lrclib(artist, title, album, duration)
    else:
        result = fetch_auto(artist, title, album, duration)

    if result:
        unverified = result.pop("unverified", False)
        if not unverified:
            _write_cache(cpath, result)
        json.dump(result, sys.stdout, ensure_ascii=False, separators=(",", ":"))
    else:
        sys.stdout.write("{}")
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
