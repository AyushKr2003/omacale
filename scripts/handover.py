"""Shared by lock-screen, notif-popups and osd-handover: a clone of an
Omarchy plugin as a build artifact, not a fork.

Both handovers go through `omarchy plugin clone`, which copies a first-party
plugin into ~/.config/omarchy/plugins/ once. Left alone, that copy freezes at
the Omarchy it was made from, and upstream fixes (PAM, the stranded-lock
recovery, the notification server) never reach it. So every sync rebuilds the
clone from the installed plugin plus Omacale's small delta:

  * every stock file is copied verbatim, except the ones a handover overrides;
  * files upstream removed are removed from the clone, apart from our own;
  * the manifest keeps the clone's identity (id, name, clonedFrom) and takes
    everything else that decides how the host loads it from stock.

Writes are compare-first: any write under the plugins folder reloads every
plugin, the custom bar included.
"""

import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import time

# The manifest fields that decide how the host loads a plugin. Identity fields
# (id, name, version, author, description, omarchy.clonedFrom) stay the clone's.
SYNCED_FIELDS = ("schemaVersion", "kinds", "keepLoaded", "entryPoints")


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read_bytes(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except OSError:
        return None


def files_under(root):
    """Relative paths of the regular files under root, hidden ones skipped
    (a `.tmp` left by an interrupted write is not part of the plugin)."""
    out = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]
        for name in filenames:
            if name.startswith("."):
                continue
            out.append(os.path.relpath(os.path.join(dirpath, name), root))
    return sorted(out)


# `import "../../Commons/X.js" as X`: a script by its place in Omarchy's shell.
SCRIPT_IMPORT = re.compile(rb'^([ \t]*import[ \t]+")(\.\./[^"\n]+\.m?js)(")', re.M)


def stock_tree(stock_dir, raw=False):
    """Every stock file but the manifest, as {relpath: bytes}. A script a
    plugin imports from elsewhere in Omarchy's shell is not at that path from
    the plugins folder, and the whole plugin would fail to load: it comes
    along, in shared/, and the import points there. `raw` leaves that out (a
    clone exactly as `omarchy plugin clone` makes it)."""
    tree = {
        rel: read_bytes(os.path.join(stock_dir, rel))
        for rel in files_under(stock_dir)
        if rel != "manifest.json"
    }
    if raw:
        return tree
    root = os.path.realpath(stock_dir)
    for rel in [r for r in tree if r.endswith(".qml")]:
        here = os.path.dirname(os.path.join(root, rel))

        def bring(m):
            source = os.path.normpath(os.path.join(here, os.fsdecode(m.group(2))))
            data = None if source.startswith(root + os.sep) else read_bytes(source)
            if data is None:
                return m.group(0)
            copy = os.path.join("shared", os.path.basename(source))
            tree[copy] = data
            target = os.path.relpath(os.path.join(root, copy), here)
            return m.group(1) + os.fsencode(target) + m.group(3)

        tree[rel] = SCRIPT_IMPORT.sub(bring, tree[rel])
    return tree


def load_json(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def desired_manifest(clone_manifest, stock_manifest):
    result = dict(clone_manifest)
    for key in SYNCED_FIELDS:
        if key in stock_manifest:
            result[key] = stock_manifest[key]
        else:
            result.pop(key, None)
    omarchy = dict(result.get("omarchy") or {})
    caps = (stock_manifest.get("omarchy") or {}).get("capabilities")
    if caps is None:
        omarchy.pop("capabilities", None)
    else:
        omarchy["capabilities"] = caps
    result["omarchy"] = omarchy
    return result


class Plan:
    """What the clone should hold, and how far it is from that."""

    def __init__(self, stock_dir, clone, desired, own=()):
        self.clone = clone
        self.desired = desired
        stock_manifest = load_json(os.path.join(stock_dir, "manifest.json")) or {}
        self.clone_manifest = load_json(os.path.join(clone, "manifest.json")) or {}
        self.manifest = desired_manifest(self.clone_manifest, stock_manifest)
        keep = set(desired) | set(own) | {"manifest.json"}
        self.extras = [rel for rel in files_under(clone) if rel not in keep]

    def stale_files(self):
        out = [
            rel for rel, data in sorted(self.desired.items())
            if read_bytes(os.path.join(self.clone, rel)) != data
        ]
        if self.manifest != self.clone_manifest:
            out.append("manifest.json")
        return out + [rel + " (removed upstream)" for rel in self.extras]

    def apply(self):
        """Bring the clone in line. Returns the paths it changed."""
        changed = []
        for rel, data in sorted(self.desired.items()):
            path = os.path.join(self.clone, rel)
            if read_bytes(path) == data:
                continue
            os.makedirs(os.path.dirname(path), exist_ok=True)
            tmp = os.path.join(os.path.dirname(path), "." + os.path.basename(path) + ".tmp")
            with open(tmp, "wb") as f:
                f.write(data)
            os.replace(tmp, path)
            changed.append(rel)
        if self.manifest != self.clone_manifest:
            path = os.path.join(self.clone, "manifest.json")
            tmp = os.path.join(self.clone, ".manifest.json.tmp")
            with open(tmp, "w") as f:
                json.dump(self.manifest, f, indent=2)
                f.write("\n")
            os.replace(tmp, path)
            changed.append("manifest.json")
        for rel in self.extras:
            os.remove(os.path.join(self.clone, rel))
            changed.append(rel)
            # Directories the removal left empty go with it.
            parent = os.path.dirname(os.path.join(self.clone, rel))
            while parent != self.clone and not os.listdir(parent):
                os.rmdir(parent)
                parent = os.path.dirname(parent)
        return changed


def clone_manifest(stock_dir, source_id, clone_id):
    """The manifest `omarchy plugin clone` writes (omarchy-plugin-clone's
    update_manifest): the clone's own id and "My <name>", the source in
    omarchy.clonedFrom, no clonePaths."""
    manifest = load_json(os.path.join(stock_dir, "manifest.json")) or {}
    name = "My " + str(manifest.get("name") or source_id)
    manifest["id"] = clone_id
    manifest["name"] = name
    if isinstance(manifest.get("barWidget"), dict):
        manifest["barWidget"]["displayName"] = name
    omarchy = manifest.get("omarchy") if isinstance(manifest.get("omarchy"), dict) else {}
    omarchy = dict(omarchy, clonedFrom=source_id)
    omarchy.pop("clonePaths", None)
    manifest["omarchy"] = omarchy
    return manifest


def place_clone(plugins_dir, clone_id, manifest, tree):
    """Put a clone in place already patched, as one rename of a hidden staging
    directory -- what `omarchy plugin clone` does, minus its copy of the stock
    files.

    That copy is the problem: the clone command enables it straight away, so
    the host compiles the *unpatched* entry point at the clone's path, and the
    QML type cache keeps that compilation for the rest of the session. The
    patch written a moment later reloads the plugin and is never seen; only a
    shell restart gets rid of it. The host ignores hidden entries in the
    plugins folder (clone staging dirs, remove backups), so nothing is
    loaded until the finished clone appears, and nothing runs until
    enable_clone()."""
    # The id comes from $USER: never a path, a hidden entry or anything the
    # host wouldn't take for a plugin id.
    if not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", clone_id) or ".." in clone_id:
        raise ValueError("not a plugin id: %r" % clone_id)
    target = os.path.join(plugins_dir, clone_id)
    if os.path.lexists(target):
        raise FileExistsError(target)
    os.makedirs(plugins_dir, exist_ok=True)
    stage = tempfile.mkdtemp(prefix=".clone.", dir=plugins_dir)
    try:
        for rel, data in tree.items():
            path = os.path.join(stage, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
        with open(os.path.join(stage, "manifest.json"), "w") as f:
            json.dump(manifest, f, indent=2)
            f.write("\n")
        os.chmod(stage, 0o755)
        os.rename(stage, target)
    except BaseException:
        shutil.rmtree(stage, ignore_errors=True)
        raise


def enable_clone(clone_id, wait=4.0):
    """Have the host discover a clone placed by place_clone() and enable it;
    enabling a clone disables the plugin it was cloned from (omarchy-plugin-
    clone's last steps). Returns an error message, or "" on success."""
    ipc("shell", "rescanPlugins")
    deadline = time.monotonic() + wait
    while True:
        try:
            rows = json.loads(ipc("shell", "listPlugins") or "[]")
        except ValueError:
            rows = []
        if any(row.get("id") == clone_id for row in rows):
            break
        if time.monotonic() > deadline:
            return "the shell did not discover %s" % clone_id
        time.sleep(0.05)
    proc = subprocess.run(
        ["omarchy", "plugin", "enable", clone_id], text=True, capture_output=True,
    )
    if proc.returncode != 0:
        return (proc.stderr or proc.stdout or "").strip() or "`omarchy plugin enable %s` failed" % clone_id
    return ""


# -------------------------------------------------------------------- health

def ipc(*args):
    try:
        proc = subprocess.run(
            ["omarchy-shell", *args], text=True, capture_output=True, timeout=10,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    return proc.stdout.strip() if proc.returncode == 0 else None


def shell_up():
    return ipc("shell", "ping") is not None


def checked(probe, tries=None):
    """Run a health probe, giving a plugin that is mid-reload a few seconds to
    come back before calling it broken. Returns (verdict, reason) with verdict
    one of "ok", "fail" or "unknown" (the shell itself is not answering, so
    nothing can be said about the plugin)."""
    if tries is None:
        # Overridable so the sandboxed tests don't sit through the waits.
        raw = os.environ.get("OMACALE_HEALTH_TRIES", "0,3,8")
        tries = [float(t) for t in raw.split(",")]
    reason = ""
    start = time.monotonic()
    for at in tries:
        wait = at - (time.monotonic() - start)
        if wait > 0:
            time.sleep(wait)
        if not shell_up():
            return "unknown", "the shell is not answering"
        ok, reason = probe()
        if ok:
            return "ok", ""
    return "fail", reason
