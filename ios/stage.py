#!/usr/bin/env python3
"""Collect the four game sites into ios/web (not committed).

Most files are identical between folders and repositories, so each is stored once
as web/blobs/<sha1>, and web/manifest.json maps site paths to blobs.
"""
import hashlib, json, os, shutil, subprocess
from pathlib import Path

IOS = Path(__file__).resolve().parent
REPO = IOS.parent
SOURCES = Path(os.environ.get("SOURCES", IOS / "upstream"))
# Pinned commits, so a build never picks up changes nobody has looked at.
REMOTE = {
    "uhh": ("uhh-some-ovo-thing-i-stole", "fb6fe64f0a37b634ddd9844aeeee43ae9fd97500"),
    "uhoh": ("uhoh", "502a823b330cf83dad186489d135d30f29cb7f02"),
    "dim": ("dimensions-modded", "b3a1f6aa3c959212552b9a6f2ecf3fd6b992e219"),
}
OVO = """1.4 1.4.1 1.4.2 1.4.3 1.4.4 1.4.5 reverse kaizo crashtestleveleditor crashtest1.4.4b
dimensions_v101 dimensions_qa_v7 dimensions_qa_v4 dimensions_qa_v3 src assets""".split()


def checkout(name, commit):
    folder = SOURCES / name
    if not folder.exists():
        folder.mkdir(parents=True)
        git = ["git", "-C", str(folder)]
        subprocess.run(git + ["init", "-q"], check=True)
        url = f"https://github.com/builtlikeluna/{name}.git"
        subprocess.run(git + ["fetch", "-q", "--depth", "1", url, commit], check=True)
        subprocess.run(git + ["checkout", "-q", "FETCH_HEAD"], check=True)
    return folder


def tree(folder, prefix):
    for path in sorted(folder.rglob("*")):
        if path.is_file() and ".git" not in path.parts:
            yield f"{prefix}/{path.relative_to(folder).as_posix()}", path


def main():
    files = {}
    for name in OVO:
        files.update(tree(REPO / name, f"ovo/{name}"))
    remote = {key: checkout(*value) for key, value in REMOTE.items()}
    for key, folder in remote.items():
        for name in ("versions", "modloader", "icons"):
            files.update(tree(folder / name, f"{key}/{name}"))
        if (folder / "analytics.js").exists():
            files[f"{key}/analytics.js"] = folder / "analytics.js"

    # Two copies of Dimensions v1.0.1 are broken (one has images older than its game
    # data and stops at 66%, one cannot create its 3D view). Use the complete copy,
    # keeping each repository's own page and modloader.
    for broken in ("ovo/dimensions_v101", "uhoh/versions/dimensions_v101"):
        for site_path, path in tree(remote["dim"] / "versions/dimensions_v101", broken):
            if path.name not in ("index.html", "modloader.js"):
                files[site_path] = path
    # This copy is missing a file it waits for before leaving the loading screen.
    files.setdefault("uhh/versions/dimensions/sdk-config.json",
                     remote["dim"] / "versions/dimensions_v102/sdk-config.json")

    out = IOS / "web"
    shutil.rmtree(out, ignore_errors=True)
    (out / "blobs").mkdir(parents=True)
    (out / "icons").mkdir()
    manifest = {}

    def add(site_path, data):
        digest = hashlib.sha1(data).hexdigest()
        blob = out / "blobs" / digest
        if not blob.exists():
            blob.write_bytes(data)
        manifest[site_path] = digest

    for site_path, path in files.items():
        data = path.read_bytes()
        # The mod menu hides keyboard mods on phones. The app has on-screen keys.
        if site_path == "ovo/src/mods/modloader/config/backend.json":
            config = json.loads(data.decode("utf-8-sig"))
            for mod in config["mods"].values():
                if "mobile" not in mod.get("platform", ["mobile"]):
                    mod["platform"].append("mobile")
            data = json.dumps(config).encode()
        add(site_path, data)

    for icon in (REPO / "assets/img").glob("*.png"):
        shutil.copy(icon, out / "icons" / icon.name)
    (out / "manifest.json").write_text(json.dumps(manifest))
    size = sum(p.stat().st_size for p in (out / "blobs").iterdir())
    print(f"{len(manifest)} files, {len(set(manifest.values()))} stored, {size >> 20} MB")


if __name__ == "__main__":
    main()
