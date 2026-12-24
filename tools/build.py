"""Compile and validate the native Blood fluid library."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "fluid"
BUILD = ROOT / ".work" / "bin"
BLOOD = ROOT / "tools" / "blood"
SUFFIX = ".dylib" if sys.platform == "darwin" else ".so"


def build(force=False):
    BUILD.mkdir(parents=True, exist_ok=True)
    dest = BUILD / ("deluge-native" + SUFFIX)
    header = BUILD / "deluge.h"
    inputs = [*SRC.glob("[a-z]*.blood"), Path(__file__), BLOOD, BLOOD.with_name("clang-darwin")]
    if (not force and dest.exists() and header.exists()
            and all(p.stat().st_mtime < dest.stat().st_mtime for p in inputs)):
        return dest
    for command in (["test", "--engine", "native"], ["check"], ["lint"],
                    ["build", "deluge", "--emit", "cdylib", "--opt", "3",
                     "--emit-header", str(header), "-o", str(dest)]):
        subprocess.run([str(BLOOD), *command], cwd=SRC, check=True)
    return dest


if __name__ == "__main__":
    print(build(force=True))
