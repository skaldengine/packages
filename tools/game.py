import re

import forms
from content import Wrong

PICTURE = "picture.jpg"
SIZE = (480, 270)
FRAMES = {0xC0, 0xC1, 0xC2}


def problems(files):
    found = []
    try:
        game = info(files)
    except Wrong as e:
        return [str(e)]
    title = game.get("title")
    if not isinstance(title, str) or not title.strip():
        found.append("game.toml: the title is missing")
    elif not re.match(rf"# {re.escape(title)}\r?\n", files.get("README.md", b"").decode("utf-8", "replace")):
        found.append(f"README.md has to begin with '# {title}', a copy gets its own title there")
    for key in ["engine", "id"]:
        if key in game:
            found.append(f"game.toml: take {key} out, a copy gets its own")
    if not any(path.startswith("bots/") and path.endswith(".luau") for path in files):
        found.append("bots/ is missing, a bot has to play the game to its end")
    if PICTURE not in files:
        found.append(f"{PICTURE} is missing, {SIZE[0]} × {SIZE[1]} pixels")
    elif size(files[PICTURE]) != SIZE:
        found.append(f"{PICTURE} is no JPEG with {SIZE[0]} × {SIZE[1]} pixels")
    return found


def info(files):
    if "game.toml" not in files:
        raise Wrong("game.toml is missing, an example is a whole game")
    try:
        return forms.table(files["game.toml"].decode("utf-8"))
    except (Wrong, UnicodeDecodeError) as e:
        raise Wrong(f"game.toml: {e}") from e


def packages(files):
    wishes = info(files).get("packages", {})
    if not isinstance(wishes, dict):
        raise Wrong("game.toml: packages is a table with a version for each name")
    for name, wish in wishes.items():
        if not isinstance(wish, str) or not forms.WISH.fullmatch(wish):
            raise Wrong(f'game.toml: packages.{name} is not a version, write one to three numbers: "0.1"')
    return wishes


def size(data):
    if data[:2] != b"\xff\xd8":
        return None
    at = 2
    while at + 9 <= len(data) and data[at] == 0xFF:
        if data[at + 1] in FRAMES:
            return int.from_bytes(data[at + 7 : at + 9]), int.from_bytes(data[at + 5 : at + 7])
        at += 2 + int.from_bytes(data[at + 2 : at + 4])
    return None
