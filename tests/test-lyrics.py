#!/usr/bin/env python3
# python3 -I tests/test-lyrics.py -- offline tests for scripts/lyrics.py parsers and safety checks
import importlib.util
import json
import os
import sys
import tempfile
import unittest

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


if __name__ == "__main__":
    unittest.main()
