import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SKALD = Path(sys.argv[1]).resolve() / "skald"
OUT = Path(sys.argv[2]).resolve()
STORE = Path.home() / ".cache/skald/packages"
KINDS = {"empty": True, "topdown2d": True, "story": False, "rpg2d": False}
BOTS = [("story", "demo"), ("story", "objects"), ("rpg", "demo"), ("effects", "demo")]
wrong = []


def skald(at, *args):
    print(f"$ skald {' '.join(args)}", flush=True)
    ran = subprocess.run([str(SKALD), *args], cwd=at, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print("\n".join(x for x in ran.stdout.splitlines() if "] Model " not in x), flush=True)
    return ran.returncode == 0, ran.stdout


def files(at):
    skip = ("cache", "packages.lock", "bots")
    all_ = [p for p in sorted(at.rglob("*")) if p.is_file() and p.relative_to(at).parts[0] not in skip]
    return {p.relative_to(at).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in all_}


def expect(what, good):
    print(f"   {'ok   ' if good else 'WRONG'} {what}", flush=True)
    if not good:
        wrong.append(what)


def trial(top, kind, has_to):
    print(f"\n=== a new game of the kind {kind}, {'' if has_to else 'with files of its own, only to look at'}", flush=True)
    game = top / kind
    expect(f"{kind}: new", skald(top, "new", kind, "--kind", kind)[0])
    for name in ("story", "rpg", "effects"):
        expect(f"{kind}: add {name}", skald(game, "package", "add", name)[0])
    print((game / "packages.lock").read_text("utf8"))
    for name, bot in BOTS:
        folder = next(STORE.glob(f"{name}-*"))
        text = (folder / f"bots/{bot}.luau").read_text("utf8")
        new = text.replace(f"-- scene: {bot}", f"-- scene: {name}/{bot}", 1)
        assert new != text
        (game / f"bots/of_{name}_{bot}.luau").parent.mkdir(exist_ok=True)
        (game / f"bots/of_{name}_{bot}.luau").write_text(new, "utf8", newline="\n")
    before = files(game)
    for name, bot in BOTS:
        good, said = skald(game, "test", f"of_{name}_{bot}")
        if has_to:
            expect(f"{kind}: {name}/{bot} is played to the end", good)
            expect(f"{kind}: {name}/{bot} needs nothing copied", "runs without" not in said)
    expect(f"{kind}: check", skald(game, "check")[0])
    expect(f"{kind}: no file of the game changed", files(game) == before)
    return game


with tempfile.TemporaryDirectory() as top:
    for kind, has_to in KINDS.items():
        game = trial(Path(top), kind, has_to)
        if kind == "empty":
            shutil.copytree(game, OUT, ignore=shutil.ignore_patterns("cache", ".git"))
            for name in ("story", "rpg", "effects"):
                shutil.copytree(next(STORE.glob(f"{name}-*")), OUT / "packages" / name)
            for path, _, names in os.walk(OUT):
                [os.chmod(os.path.join(path, n), 0o644) for n in names]
print(f"\n{len(wrong)} wrong", *wrong, sep="\n")
sys.exit(bool(wrong))
