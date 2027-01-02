#!/usr/bin/env python3
"""python3 tests/test-handover.py -- scripts/handover.py's stock_tree: a clone
must load from the plugins folder, scripts from elsewhere in the shell included."""
import os
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts"))
import handover

with tempfile.TemporaryDirectory() as shell:
    def write(rel, text):
        path = os.path.join(shell, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f:
            f.write(text)

    write("Commons/Geo.js", "geo")
    write("plugins/n/manifest.json", "{}")
    write("plugins/n/logic.js", "logic")
    write("plugins/n/Toast.qml", 'import QtQuick\nimport "logic.js" as L\nimport "../../Commons/Geo.js" as G\n')
    write("plugins/n/sub/Card.qml", 'import "../../../Commons/Geo.js" as G\nimport "../logic.js" as L\nimport "../../gone.js" as X\n')
    stock = os.path.join(shell, "plugins/n")

    tree = handover.stock_tree(stock)
    assert tree["shared/Geo.js"] == b"geo"
    assert tree["Toast.qml"] == b'import QtQuick\nimport "logic.js" as L\nimport "shared/Geo.js" as G\n'
    # Its own files, and one that isn't there, are left alone.
    assert tree["sub/Card.qml"] == b'import "../shared/Geo.js" as G\nimport "../logic.js" as L\nimport "../../gone.js" as X\n'
    raw = handover.stock_tree(stock, raw=True)
    assert "shared/Geo.js" not in raw and b"../../Commons" in raw["Toast.qml"]
    assert "manifest.json" not in tree
print("all passed")
