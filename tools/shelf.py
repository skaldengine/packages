from dataclasses import dataclass

REPOSITORY = "skaldengine/packages"
SITE = "https://skaldengine.github.io/packages"


@dataclass(frozen=True)
class Shelf:
    kind: str
    folder: str
    registry: str
    list: str
    before: str

    def tag(self, name, version):
        return f"{self.before}{name}-{version}"

    def has(self, tag):
        return (tag.count("-") > 1) == bool(self.before)

    def picture(self, name, version):
        return f"v1/pictures/{name}-{version}.jpg"


PACKAGES = Shelf("package", "packages", "registry", "v1/index.json", "")
EXAMPLES = Shelf("example", "examples", "registry/examples", "v1/examples.json", "example-")
SHELVES = [PACKAGES, EXAMPLES]


def shelf(kind):
    return next(s for s in SHELVES if s.kind == kind)


def address(tag):
    return f"https://github.com/{REPOSITORY}/releases/download/{tag}/{tag}.zip"
