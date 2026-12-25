#!/usr/bin/env python3
# python3 -I tests/test-lyrics.py -- offline tests for scripts/lyrics.py parsers and safety checks
import hashlib
import importlib.util
import io
import json
import os
import sys
import tempfile
import threading
import time
import unittest
from unittest import mock

SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "lyrics.py")
spec = importlib.util.spec_from_file_location("lyrics", SCRIPT)
lyrics = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lyrics)


class TestQueryCleaning(unittest.TestCase):
    def test_clean_artist_and_primary(self):
        self.assertEqual(lyrics.clean_artist_query("Synth Wave - Topic"), "Synth Wave")
        self.assertEqual(lyrics.primary_artist_query("Nova feat. Echo"), "Nova")
        self.assertEqual(lyrics.primary_artist_query("Alpha, Beta"), "Alpha")
        self.assertEqual(lyrics.primary_artist_query("Solo Artist"), "Solo Artist")

    def test_clean_title(self):
        self.assertEqual(
            lyrics.clean_title_query("Midnight Run (Official Music Video) [HD]"),
            "Midnight Run",
        )
        self.assertEqual(lyrics.clean_title_query("Static (Explicit)"), "Static")


class TestTtmlParser(unittest.TestCase):
    def test_words_bg_agents_and_metadata(self):
        xml = """<?xml version="1.0" encoding="UTF-8"?>
<tt xmlns="http://www.w3.org/ns/ttml"
    xmlns:ttm="http://www.w3.org/ns/ttml#metadata"
    xmlns:itunes="http://music.apple.com/lyric-ttml-extensions">
  <head>
    <metadata>
      <iTunesMetadata>
        <translations>
          <translation xml:lang="fr">
            <text for="L1">Bonjour le monde</text>
          </translation>
        </translations>
        <transliterations>
          <transliteration>
            <text for="L2">Konnichiwa sekai</text>
          </transliteration>
        </transliterations>
      </iTunesMetadata>
    </metadata>
  </head>
  <body>
    <div>
      <p begin="00:01.00" end="00:04.00" ttm:agent="v1" itunes:key="L1">
        <span begin="1.0s" end="1.4s">Hel</span><span begin="1.4s" end="1.8s">lo </span><span begin="1.8s" end="2.5s">world</span>
        <span ttm:role="x-bg"><span begin="2.6s" end="3.1s">(echo </span><span begin="3.1s" end="3.6s">softly)</span></span>
      </p>
      <p begin="00:05.00" end="00:08.00" ttm:agent="v2" itunes:key="L2">
        <span begin="5.0s" end="5.5s">Reply </span><span begin="5.5s" end="6.0s">here</span>
      </p>
      <p begin="00:09.00" end="00:11.00" ttm:agent="v1" itunes:key="L3">Plain timed line</p>
    </div>
  </body>
</tt>"""
        lines = lyrics.parse_ttml(xml)
        self.assertEqual(len(lines), 3)

        l1 = lines[0]
        self.assertAlmostEqual(l1["time"], 1.0)
        self.assertAlmostEqual(l1["endTime"], 4.0)
        self.assertEqual(l1["agent"], "v1")
        self.assertEqual(l1["text"], "Hello world")
        self.assertEqual(len(l1["words"]), 3)
        self.assertEqual(l1["words"][0]["text"], "Hel")
        self.assertFalse(l1["words"][0]["trailingSpace"])
        self.assertEqual(l1["words"][1]["text"], "lo")
        self.assertTrue(l1["words"][1]["trailingSpace"])
        self.assertEqual(l1["bgText"], "echo softly")
        self.assertEqual(len(l1["bgWords"]), 2)
        self.assertEqual(l1["bgWords"][0]["text"], "echo")
        self.assertEqual(l1["bgWords"][1]["text"], "softly")
        self.assertEqual(l1["translation"], "Bonjour le monde")
        self.assertEqual(l1["romanization"], "")

        l2 = lines[1]
        self.assertEqual(l2["agent"], "v2")
        self.assertEqual(l2["text"], "Reply here")
        self.assertEqual(l2["romanization"], "Konnichiwa sekai")

        l3 = lines[2]
        self.assertEqual(l3["text"], "Plain timed line")
        self.assertEqual(l3["words"], [])
        self.assertAlmostEqual(l3["time"], 9.0)

    def test_doctype_and_entity_refused(self):
        doctype = '<?xml version="1.0"?><!DOCTYPE tt [<!ENTITY x "boom">]><tt><body><div><p begin="1s" end="2s">&x;</p></div></body></tt>'
        self.assertEqual(lyrics.parse_ttml(doctype), [])
        entity_only = '<!ENTITY foo "bar"><tt><body><div><p begin="1s" end="2s">hi</p></div></body></tt>'
        self.assertEqual(lyrics.parse_ttml(entity_only), [])

    def test_oversized_xml_refused(self):
        big = "<tt>" + ("a" * (lyrics.MAX_RESPONSE_BYTES + 10)) + "</tt>"
        self.assertEqual(lyrics.parse_ttml(big), [])

    def test_whitespace_tail_between_spans(self):
        xml = """<tt><body><div>
          <p begin="1s" end="3s">
            <span begin="1.0s" end="1.5s">One</span> <span begin="1.5s" end="2.0s">two</span>
          </p>
        </div></body></tt>"""
        lines = lyrics.parse_ttml(xml)
        self.assertEqual(lines[0]["text"], "One two")
        self.assertTrue(lines[0]["words"][0]["trailingSpace"])


class TestLyricsPlusParser(unittest.TestCase):
    def test_words_bg_agent_notes(self):
        sample = {
            "metadata": {"source": "Sample", "title": "City Lights", "artist": "Unit", "album": "Tests"},
            "lyrics": [
                {
                    "time": 1000,
                    "duration": 2500,
                    "text": "Run fast (run)",
                    "translation": "Courir vite",
                    "transliteration": "ran fasuto",
                    "syllabus": [
                        {"time": 1000, "duration": 500, "text": "Run "},
                        {"time": 1500, "duration": 800, "text": "fast "},
                        {"time": 2300, "duration": 600, "text": "(run)", "isBackground": True},
                    ],
                    "element": {"key": "L1", "singer": "v1"},
                },
                {
                    "time": 4000,
                    "duration": 1800,
                    "text": "Second singer",
                    "syllabus": [],
                    "element": {"key": "L2", "singer": "v2"},
                },
                {
                    "time": 6000,
                    "duration": 900,
                    "text": "(Ooh)",
                    "syllabus": [{"time": 6000, "duration": 900, "text": "(Ooh)"}],
                    "element": {"key": "L3", "singer": "v1", "isBackground": True},
                },
            ],
        }
        lines, meta = lyrics.parse_lyricsplus_json(json.dumps(sample))
        self.assertEqual(meta["source"], "Sample")
        self.assertEqual(len(lines), 3)

        self.assertAlmostEqual(lines[0]["time"], 1.0)
        self.assertAlmostEqual(lines[0]["endTime"], 3.5)
        self.assertEqual(lines[0]["text"], "Run fast")
        self.assertEqual(lines[0]["bgText"], "run")
        self.assertEqual(lines[0]["agent"], "v1")
        self.assertEqual(lines[0]["translation"], "Courir vite")
        self.assertEqual(lines[0]["romanization"], "ran fasuto")
        self.assertEqual(len(lines[0]["words"]), 2)
        self.assertTrue(lines[0]["words"][0]["trailingSpace"])

        self.assertEqual(lines[1]["text"], "Second singer")
        self.assertEqual(lines[1]["words"], [])
        self.assertEqual(lines[1]["agent"], "v2")

        self.assertEqual(lines[2]["text"], "")
        self.assertEqual(lines[2]["bgText"], "Ooh")


class TestLrcParser(unittest.TestCase):
    def test_keeps_blank_lines(self):
        lrc = "[ar:Test]\n[00:05.00]Line one\n[00:09.50]\n[00:15.00]Line two\n"
        lines = lyrics.parse_lrc(lrc)
        self.assertEqual(len(lines), 3)
        self.assertEqual(lines[0]["text"], "Line one")
        self.assertEqual(lines[1]["text"], "")
        self.assertAlmostEqual(lines[1]["time"], 9.5)
        self.assertEqual(lines[2]["text"], "Line two")

    def test_good_threshold(self):
        few = "\n".join(f"[00:0{i}.00]a" for i in range(5))
        six = "\n".join(f"[00:0{i}.00]a" for i in range(6))
        self.assertFalse(lyrics.is_good_lrc(few))
        self.assertTrue(lyrics.is_good_lrc(six))


class TestCache(unittest.TestCase):
    def test_empty_never_cached_and_prune(self):
        with tempfile.TemporaryDirectory() as tmp:
            old = os.environ.get("XDG_CACHE_HOME")
            os.environ["XDG_CACHE_HOME"] = tmp
            try:
                p = lyrics._cache_path("auto", "A", "T", "", "100")
                lyrics._write_cache(p, {})
                self.assertFalse(os.path.exists(p))
                lyrics._write_cache(p, {"provider": "lrclib", "sync": "line", "match": {}, "lines": [{"time": 1.0, "text": "x"}]})
                self.assertTrue(os.path.exists(p))
                self.assertIsNotNone(lyrics._read_cache(p))

                cdir = lyrics._cache_dir()
                for i in range(lyrics.MAX_CACHE_FILES + 5):
                    fp = os.path.join(cdir, f"f{i:04d}.json")
                    with open(fp, "w", encoding="utf-8") as f:
                        f.write("{}")
                    os.utime(fp, (1000 + i, 1000 + i))
                lyrics._prune_cache(cdir)
                left = [n for n in os.listdir(cdir) if n.endswith(".json")]
                self.assertEqual(len(left), lyrics.MAX_CACHE_FILES)
            finally:
                if old is None:
                    os.environ.pop("XDG_CACHE_HOME", None)
                else:
                    os.environ["XDG_CACHE_HOME"] = old

    def test_cache_path_is_versioned(self):
        unversioned = hashlib.sha256(
            "\x00".join(("auto", "Artist", "Title", "Album", "282")).encode("utf-8")
        ).hexdigest() + ".json"
        actual = os.path.basename(lyrics._cache_path("auto", "Artist", "Title", "Album", "282"))
        self.assertNotEqual(actual, unversioned)


def _word_line(t, end_t, text, bg_start=None):
    words = [{"start": t, "end": t + 0.5, "text": text, "trailingSpace": False}]
    bg_words = []
    if bg_start is not None:
        bg_words = [{"start": bg_start, "end": bg_start + 0.4, "text": "echo", "trailingSpace": False}]
    return lyrics._make_line(t, end_t, text, words=words, bg_text="echo" if bg_words else "", bg_words=bg_words)


def _lrc_lines(times_texts):
    return [lyrics._make_line(t, 0.0, text) for t, text in times_texts]


def _make_lrc_body(offset=0.0, count=6):
    return "\n".join(f"[{int((offset + i * 5) // 60):02d}:{(offset + i * 5) % 60:05.2f}]Line {i}" for i in range(count))


class TestReferenceAlignment(unittest.TestCase):
    def test_constant_offset_and_prefix_unicode(self):
        src = [
            _word_line(2.0, 5.0, "I found a love!", bg_start=3.5),
            _word_line(7.0, 10.0, "Café — für mich"),
            _word_line(12.0, 0.0, "Just dive right in"),
            _word_line(17.0, 20.0, "Follow my lead"),
        ]
        # Different punctuation/case, unicode casefold, an empty line, and a split-line prefix match.
        ref = _lrc_lines([
            (19.9, "i found a love for me"),
            (21.0, "   "),
            (25.1, "CAFÉ FÜR MICH"),
            (30.0, "Just dive right in"),
            (35.0, "FOLLOW MY LEAD"),
        ])
        off = lyrics.align_to_reference(src, ref)
        self.assertIsNotNone(off)
        self.assertIsNot(off, False)
        self.assertAlmostEqual(off, 18.0, places=2)

    def test_shift_lines_words_bg_endtime_and_clamp(self):
        src = [
            _word_line(2.0, 5.0, "first", bg_start=3.5),
            _word_line(1.0, 0.0, "unknown end", bg_start=0.5),
        ]
        shifted = lyrics.shift_lines(src, 18.0)
        self.assertIsNot(shifted, src)
        self.assertAlmostEqual(src[0]["time"], 2.0)  # original untouched
        self.assertAlmostEqual(shifted[0]["time"], 20.0)
        self.assertAlmostEqual(shifted[0]["endTime"], 23.0)
        self.assertAlmostEqual(shifted[0]["words"][0]["start"], 20.0)
        self.assertAlmostEqual(shifted[0]["words"][0]["end"], 20.5)
        self.assertAlmostEqual(shifted[0]["bgWords"][0]["start"], 21.5)
        self.assertAlmostEqual(shifted[0]["bgWords"][0]["end"], 21.9)
        self.assertEqual(shifted[1]["endTime"], 0.0)

        clamped = lyrics.shift_lines(src, -3.0)
        self.assertEqual(clamped[0]["time"], 0.0)
        self.assertEqual(clamped[0]["words"][0]["start"], 0.0)
        self.assertEqual(clamped[0]["words"][0]["end"], 0.0)
        self.assertEqual(clamped[0]["bgWords"][0]["start"], 0.5)
        self.assertEqual(clamped[1]["endTime"], 0.0)

    def test_different_cut_returns_false(self):
        texts = [f"Unique lyric line {i}" for i in range(6)]
        src = [_word_line(i * 5.0, i * 5.0 + 3.0, t) for i, t in enumerate(texts)]
        # Half the lines shifted heavily -> not a single constant offset.
        ref = _lrc_lines([(i * 5.0 + (0.0 if i < 3 else 25.0), t) for i, t in enumerate(texts)])
        self.assertIs(lyrics.align_to_reference(src, ref), False)

    def test_too_few_pairs_returns_none(self):
        src = [_word_line(i * 5.0, i * 5.0 + 2.0, f"Line {i}") for i in range(3)]
        ref = _lrc_lines([(i * 5.0 + 18.0, f"Line {i}") for i in range(3)])
        self.assertIsNone(lyrics.align_to_reference(src, ref))

        # 4 matching lines out of 20 is below the 25% threshold.
        many_src = [_word_line(i * 2.0, i * 2.0 + 1.0, f"Src {i}" if i >= 4 else f"Same {i}") for i in range(20)]
        many_ref = _lrc_lines([(i * 2.0 + 18.0, f"Ref {i}" if i >= 4 else f"Same {i}") for i in range(20)])
        self.assertIsNone(lyrics.align_to_reference(many_src, many_ref))


class TestFetchLrclibDuration(unittest.TestCase):
    def test_far_get_falls_back_to_closer_search(self):
        album_rec = {"duration": 263, "trackName": "Perfect", "artistName": "Ed Sheeran",
                     "albumName": "Divide", "syncedLyrics": _make_lrc_body(2.63)}
        video_rec = {"duration": 280, "trackName": "Perfect", "artistName": "Ed Sheeran",
                     "albumName": "", "syncedLyrics": _make_lrc_body(20.52)}
        calls = []

        def fake_get(url, headers):
            calls.append(url)
            if "/api/get?" in url:
                return 200, json.dumps(album_rec).encode("utf-8")
            if "/api/search?" in url:
                return 200, json.dumps([album_rec, video_rec]).encode("utf-8")
            return 404, None

        with mock.patch.object(lyrics, "_http_get", side_effect=fake_get):
            res = lyrics.fetch_lrclib("Ed Sheeran", "Perfect", "", 282.0)

        self.assertIsNotNone(res)
        self.assertEqual(res["duration"], 280.0)
        self.assertAlmostEqual(res["lines"][0]["time"], 20.52, places=2)
        self.assertTrue(any("/api/search?" in u for u in calls))

    def test_close_get_skips_search_and_invalid_duration_defaults_zero(self):
        close_rec = {"duration": 281, "trackName": "T", "artistName": "A", "syncedLyrics": _make_lrc_body(1.0)}
        calls = []

        def fake_get(url, headers):
            calls.append(url)
            return 200, json.dumps(close_rec).encode("utf-8")

        with mock.patch.object(lyrics, "_http_get", side_effect=fake_get):
            res = lyrics.fetch_lrclib("A", "T", "", 282.0)
        self.assertEqual(len(calls), 1)
        self.assertEqual(res["duration"], 281.0)

        no_dur_rec = {"duration": "bad", "trackName": "T", "artistName": "A", "syncedLyrics": _make_lrc_body(1.0)}
        with mock.patch.object(lyrics, "_http_get", return_value=(200, json.dumps(no_dur_rec).encode("utf-8"))):
            res2 = lyrics.fetch_lrclib("A", "T", "", 0.0)
        self.assertEqual(res2["duration"], 0.0)
        self.assertIsInstance(res2["duration"], float)


class TestFetchAutoAlignment(unittest.TestCase):
    def _word_result(self, provider, lines):
        return {"provider": provider, "sync": "word", "match": {}, "lines": lines}

    def _lrc_result(self, lines, duration=280.0):
        return {"provider": "lrclib", "sync": "line", "duration": duration, "match": {}, "lines": lines}

    def test_constant_offset_shifts_words_bg_and_endtime(self):
        texts = [f"Verse line {i}" for i in range(6)]
        word_lines = [_word_line(2.0 + i * 5.0, 5.0 + i * 5.0, t, bg_start=3.0 + i * 5.0) for i, t in enumerate(texts)]
        word_lines[-1]["endTime"] = 0.0
        ref_lines = _lrc_lines([(20.0 + i * 5.0, t) for i, t in enumerate(texts)])

        with mock.patch.object(lyrics, "fetch_boidu", return_value=None), \
             mock.patch.object(lyrics, "fetch_lyricsplus", return_value=self._word_result("lyricsplus", word_lines)), \
             mock.patch.object(lyrics, "fetch_lrclib", return_value=self._lrc_result(ref_lines, 280.0)):
            res = lyrics.fetch_auto("Ed Sheeran", "Perfect", "", 282.0)

        self.assertEqual(res["provider"], "lyricsplus")
        self.assertAlmostEqual(res["lines"][0]["time"], 20.0)
        self.assertAlmostEqual(res["lines"][0]["endTime"], 23.0)
        self.assertAlmostEqual(res["lines"][0]["words"][0]["start"], 20.0)
        self.assertAlmostEqual(res["lines"][0]["bgWords"][0]["start"], 21.0)
        self.assertEqual(res["lines"][-1]["endTime"], 0.0)
        self.assertNotIn("unverified", res)

    def test_different_cut_returns_lrclib_when_no_word_provider_fits(self):
        texts = [f"Verse line {i}" for i in range(6)]
        bad_lines = [_word_line(i * 5.0 + (0.0 if i < 3 else 25.0), i * 5.0 + 3.0, t) for i, t in enumerate(texts)]
        ref_lines = _lrc_lines([(i * 5.0, t) for i, t in enumerate(texts)])
        lrc_res = self._lrc_result(ref_lines, 280.0)

        with mock.patch.object(lyrics, "fetch_boidu", return_value=self._word_result("boidu", bad_lines)), \
             mock.patch.object(lyrics, "fetch_lyricsplus", return_value=self._word_result("lyricsplus", bad_lines)), \
             mock.patch.object(lyrics, "fetch_lrclib", return_value=lrc_res):
            res = lyrics.fetch_auto("A", "T", "", 282.0)

        self.assertEqual(res["provider"], "lrclib")

    def test_too_few_pairs_keeps_words_unchanged(self):
        word_lines = [_word_line(2.0 + i * 5.0, 5.0 + i * 5.0, f"Word line {i}") for i in range(4)]
        ref_lines = _lrc_lines([(20.0 + i * 5.0, f"Other line {i}") for i in range(4)])

        with mock.patch.object(lyrics, "fetch_boidu", return_value=self._word_result("boidu", word_lines)), \
             mock.patch.object(lyrics, "fetch_lyricsplus", return_value=None), \
             mock.patch.object(lyrics, "fetch_lrclib", return_value=self._lrc_result(ref_lines, 280.0)):
            res = lyrics.fetch_auto("A", "T", "", 282.0)

        self.assertEqual(res["provider"], "boidu")
        self.assertAlmostEqual(res["lines"][0]["time"], 2.0)

    def test_reference_with_wrong_duration_ignored(self):
        texts = [f"Verse line {i}" for i in range(6)]
        word_lines = [_word_line(2.0 + i * 5.0, 5.0 + i * 5.0, t) for i, t in enumerate(texts)]
        ref_lines = _lrc_lines([(20.0 + i * 5.0, t) for i, t in enumerate(texts)])

        with mock.patch.object(lyrics, "fetch_boidu", return_value=self._word_result("boidu", word_lines)), \
             mock.patch.object(lyrics, "fetch_lyricsplus", return_value=None), \
             mock.patch.object(lyrics, "fetch_lrclib", return_value=self._lrc_result(ref_lines, 263.0)):
            res = lyrics.fetch_auto("A", "T", "", 282.0)

        self.assertAlmostEqual(res["lines"][0]["time"], 2.0)
        self.assertNotIn("unverified", res)

    def test_same_timing_unchanged(self):
        texts = [f"Verse line {i}" for i in range(6)]
        word_lines = [_word_line(2.0 + i * 5.0, 5.0 + i * 5.0, t) for i, t in enumerate(texts)]
        # Offset 0.4 s is below the 0.7 s shift threshold.
        ref_lines = _lrc_lines([(2.4 + i * 5.0, t) for i, t in enumerate(texts)])

        with mock.patch.object(lyrics, "fetch_boidu", return_value=self._word_result("boidu", word_lines)), \
             mock.patch.object(lyrics, "fetch_lyricsplus", return_value=None), \
             mock.patch.object(lyrics, "fetch_lrclib", return_value=self._lrc_result(ref_lines, 280.0)):
            res = lyrics.fetch_auto("A", "T", "", 282.0)

        self.assertAlmostEqual(res["lines"][0]["time"], 2.0)

    def test_hung_lrclib_marks_unverified_and_main_skips_cache(self):
        word_lines = [_word_line(2.0, 5.0, "Hello")]
        release = threading.Event()

        def slow_lrclib(*args):
            release.wait(2.0)
            return None

        with tempfile.TemporaryDirectory() as tmp:
            old_cache = os.environ.get("XDG_CACHE_HOME")
            os.environ["XDG_CACHE_HOME"] = tmp
            buf = io.StringIO()
            try:
                t0 = time.monotonic()
                with mock.patch.object(lyrics, "LRCLIB_VERIFY_TIMEOUT", 0.05), \
                     mock.patch.object(lyrics, "fetch_boidu", return_value=self._word_result("boidu", word_lines)), \
                     mock.patch.object(lyrics, "fetch_lyricsplus", return_value=None), \
                     mock.patch.object(lyrics, "fetch_lrclib", side_effect=slow_lrclib), \
                     mock.patch.object(sys, "stdout", buf):
                    lyrics.main(["auto", "A", "T", "", "282"])
                elapsed = time.monotonic() - t0
                release.set()

                self.assertLess(elapsed, 0.5)
                out = json.loads(buf.getvalue())
                self.assertEqual(out["provider"], "boidu")
                self.assertNotIn("unverified", out)
                cpath = lyrics._cache_path("auto", "A", "T", "", "282")
                self.assertFalse(os.path.exists(cpath))
            finally:
                release.set()
                if old_cache is None:
                    os.environ.pop("XDG_CACHE_HOME", None)
                else:
                    os.environ["XDG_CACHE_HOME"] = old_cache


if __name__ == "__main__":
    unittest.main()
