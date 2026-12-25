# The sum of a package

The sum covers what is in a package, not how it is packed. So a folder, a Git checkout and an archive of the same version have the same one.

1. Take all files in the folder of the package. Leave out every file and folder whose name begins with a dot, for example `.git` and `.gitignore`. Empty folders do not count.
2. The path of a file begins in the folder of the package, has `/` between the folders on every system, and no `./` in front. It is UTF-8 and is taken as it is, without changing capitals or accents. A line break in a path is an error, a link too.
3. Sort the paths by their bytes, as a whole and not folder by folder: `a-b`, `a.b`, `a/b`, `a_b`.
4. Write one line per file: the SHA-256 of its bytes as 64 digits `0-9a-f`, two spaces, the path, a line feed (`0a`). The last line ends with a line feed as well.
5. The sum is `h1:` and the SHA-256 of these lines, again as 64 digits `0-9a-f`. Without any file it is the SHA-256 of nothing.

The bytes of the files count as they are. A file with CRLF at the ends of its lines has another sum than one with LF, which is why Git changes no line ends in this repository.

With the tools of Linux, in the folder of a package (Git Bash on Windows writes ` *` instead of two spaces and gets another sum):

```sh
find . -type f -not -path '*/.*' | sed 's|^\./||' | LC_ALL=C sort | xargs -d '\n' sha256sum | sha256sum
```

[`tests/files/sum.json`](../tests/files/sum.json) is the test vector: the files with their content as hexadecimal digits, the lines of step 4 and the sum. Every program that computes the sum should pass it. Here it is `content_sum` in [`tools/content.py`](../tools/content.py).

## The archive

A zip with the same paths, `package.toml` at the top and no folder around it. It has only plain files: no links, no entries for folders, nothing whose name begins with a dot, because the sum would not cover it. The list has size and SHA-256 of the zip as well, to be checked before unpacking.
