import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from content import pack, read_folder

SKALD, GAMES = Path(sys.argv[1]).resolve() / "skald", Path(sys.argv[2]).resolve()


def run(at, *args):
    start = time.monotonic()
    done = subprocess.run([SKALD, *args], cwd=at, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return done.returncode == 0, time.monotonic() - start, done.stdout.decode("utf8", "replace")


def one(name):
    lines, good = [], True
    ok, took, said = run(GAMES, "new", name, "--kind", name)
    lines.append(f"{name}: new {ok} {took:.1f} s")
    files = read_folder(GAMES / name)
    sizes = {}
    for path, data in files.items():
        folder = path.split("/")[0] if "/" in path else "."
        sizes[folder] = sizes.get(folder, 0) + len(data)
    lines.append(f"  {len(files)} files, {sum(sizes.values()) / 1e6:.2f} MB, zip {len(pack(files)) / 1e6:.2f} MB")
    lines.append("  " + ", ".join(f"{k} {v / 1e6:.2f}" for k, v in sorted(sizes.items(), key=lambda s: -s[1]) if v > 9999))
    for step in ["check", "test"]:
        ok, took, said = run(GAMES / name, step)
        good &= ok
        lines.append(f"  {step} {ok} {took:.1f} s")
        if not ok:
            lines.append(said[-3000:])
    print("\n".join(lines), flush=True)
    return good


GAMES.mkdir()
names = [k["name"] for k in json.loads(run(GAMES, "new", "--list")[2])["kinds"]]
start = time.monotonic()
with ThreadPoolExecutor(2) as pool:
    done = list(pool.map(one, names))
print(f"{len(names)} games in {time.monotonic() - start:.0f} s")
sys.exit(not all(done))
