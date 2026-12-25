import re
import tomllib

SPACE = r"[ \t\r\n\v\f]"
SKIP = rf"\\z{SPACE}*+|\\\r\n|\\."
COMMENT = re.compile(r"--(?:\[(?P<level>=*)\[.*?(?:\](?P=level)\]|\Z)|[^\r\n]*+)", re.DOTALL)
LONG = re.compile(r"\[(?P<level>=*)\[(?P<text>.*?)(?:\](?P=level)\]|\Z)", re.DOTALL)
QUOTED = {
    '"': re.compile(rf'"(?P<text>(?:{SKIP}|[^"\\\r\n])*+)"?', re.DOTALL),
    "'": re.compile(rf"'(?P<text>(?:{SKIP}|[^'\\\r\n])*+)'?", re.DOTALL),
}
SECTION = re.compile(rf"(?P<text>(?:\\u\{{|{SKIP}|[^`\{{\\\r\n])*+)(?P<end>[`{{]?)", re.DOTALL)
PLAIN = re.compile(r"[^-\[\"'`{}]+")
ESCAPE = re.compile(
    rf"\\(?:(?P<z>z{SPACE}*+)|(?P<line>\r\n|\r|\n)|x(?P<hex>[0-9a-fA-F]{{2}})"
    r"|u\{(?P<unicode>[0-9a-fA-F]{1,16})\}|(?P<number>[0-9]{1,3})|(?P<other>.))",
    re.DOTALL,
)
LETTERS = dict(zip("abfnrtv", "\a\b\f\n\r\t\v"))
NETWORK = re.compile(r"skald/net\b|\b_net\b", re.ASCII)


def unescaped(text):
    def meant(found):
        if found["z"]:
            return ""
        if found["line"]:
            return "\n"
        code = int(found["hex"] or found["unicode"] or "0", 16) or int(found["number"] or 0)
        if found["other"] is None:
            return chr(code) if code < 0x110000 else ""
        return LETTERS.get(found["other"], found["other"])

    return ESCAPE.sub(meant, text)


def without_comments(script):
    code, braces, at = [], [], 0

    def take(found):
        code.append(f" {unescaped(found['text'])} ")
        return found.end()

    def section(start):
        found = SECTION.match(script, start)
        if found["end"] == "{":
            braces.append("`")
        return take(found)

    while at < len(script):
        sign = script[at]
        if comment := COMMENT.match(script, at):
            code.append(" ")
            at = comment.end()
        elif sign in QUOTED:
            at = take(QUOTED[sign].match(script, at))
        elif long := LONG.match(script, at):
            code.append(f" {long['text']} ")
            at = long.end()
        elif sign == "`" or sign == "}" and braces and braces[-1] == "`":
            if sign == "}":
                braces.pop()
            code.append(sign)
            at = section(at + 1)
        else:
            if sign == "{" and braces:
                braces.append(sign)
            elif sign == "}" and braces:
                braces.pop()
            plain = PLAIN.match(script, at)
            code.append(plain[0] if plain else sign)
            at = plain.end() if plain else at + 1
    return "".join(code)


def texts(value):
    if isinstance(value, dict):
        for key, inside in value.items():
            yield key
            yield from texts(inside)
    elif isinstance(value, list):
        for inside in value:
            yield from texts(inside)
    elif isinstance(value, str):
        yield value


def asks_for_network(path, data):
    text, kind = data.decode("latin-1"), path.rpartition(".")[2]
    if kind == "luau":
        return NETWORK.search(without_comments(text)) is not None
    if kind not in ("toml", "talk"):
        return False
    parts = [text]
    if kind == "toml":
        try:
            parts = texts(tomllib.loads(data.decode("utf-8")))
        except (tomllib.TOMLDecodeError, UnicodeDecodeError):
            pass
    return any(NETWORK.search(part) or NETWORK.search(unescaped(part)) for part in parts)
