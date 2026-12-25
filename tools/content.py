import hashlib
import io
import os
import re
import zipfile
from pathlib import Path

ENDINGS = set(
    "toml luau slang md txt json csv talk glb skraw png jpg webp ktx2 ies wav ogg flac ttf otf".split()
)
BARE = {"LICENSE"}
DEVICES = re.compile(r"(con|prn|aux|nul|com[0-9]|lpt[0-9])(\..*)?", re.IGNORECASE)
PART = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*")
LARGEST = 512 * 1024 * 1024
DAY = (1980, 1, 1, 0, 0, 0)


class Wrong(Exception):
    pass


def left_out(path):
    return any(part.startswith(".") for part in path.split("/"))


def content_sum(files):
    lines = []
    for path in sorted(files, key=str.encode):
        if left_out(path):
            continue
        if "\n" in path or "\r" in path:
            raise Wrong(f"{path!r} has a line break in its name, rename it")
        lines.append(f"{hashlib.sha256(files[path]).hexdigest()}  {path}\n")
    return "h1:" + hashlib.sha256("".join(lines).encode()).hexdigest()


def read_folder(folder):
    folder = Path(folder)
    files = {}
    for at, folders, names in os.walk(folder):
        folders[:] = [name for name in folders if not name.startswith(".")]
        for name in folders + names:
            path = Path(at, name)
            shown = path.relative_to(folder).as_posix()
            if left_out(shown):
                continue
            if path.is_symlink():
                raise Wrong(f"'{shown}' is a link, put the file itself there")
            if name in names:
                files[shown] = path.read_bytes()
    return files


def name_problem(path):
    for part in path.split("/"):
        if not PART.fullmatch(part) or part.endswith("."):
            return f"'{path}' cannot be a name here, use a-z, A-Z, 0-9, '_', '-' and '.'"
        if DEVICES.fullmatch(part):
            return f"'{path}' has a name that Windows keeps for itself, rename it"
    name = path.rsplit("/", 1)[-1]
    if name not in BARE and name.rpartition(".")[2] not in ENDINGS:
        return f"'{path}' is not a kind of file a package may have, allowed are {' '.join(sorted(ENDINGS))}"
    return None


def problems(files):
    found = [problem for problem in map(name_problem, sorted(files)) if problem]
    seen = {}
    for path in sorted(files):
        parts = path.split("/")
        for end in range(1, len(parts) + 1):
            part = "/".join(parts[:end])
            other = seen.setdefault(part.lower(), part)
            if other != part:
                found.append(f"'{other}' and '{part}' differ only in capital letters, rename one")
            if end < len(parts) and part in files:
                found.append(f"'{part}' is a file and a folder")
    if sum(map(len, files.values())) > LARGEST:
        found.append(f"the files are larger than {LARGEST // 1024 // 1024} MB together")
    return sorted(set(found))


def pack(files):
    data = io.BytesIO()
    with zipfile.ZipFile(data, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(files, key=str.encode):
            entry = zipfile.ZipInfo(path, DAY)
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, files[path])
    return data.getvalue()


def unpack(data):
    files = {}
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            entries = archive.infolist()
            if sum(entry.file_size for entry in entries) > LARGEST:
                raise Wrong("the archive is too large when unpacked")
            for entry in entries:
                kind = entry.external_attr >> 28
                if entry.is_dir() or kind not in (0, 8):
                    raise Wrong(f"'{entry.filename}' in the archive is not a plain file")
                if entry.filename in files:
                    raise Wrong(f"'{entry.filename}' is in the archive twice")
                files[entry.filename] = archive.read(entry)
    except (zipfile.BadZipFile, NotImplementedError, RuntimeError, EOFError) as e:
        raise Wrong(f"the archive cannot be read: {e}") from e
    found = problems(files)
    if found:
        raise Wrong("; ".join(found))
    return files
