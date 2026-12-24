"""A checked Python/Blood ABI bridge shared by Blender and the baker."""
from pathlib import Path
import ctypes as ct
import re
import numpy as np
from build import SRC, build

_TYPES = {"u32": ct.c_uint32, "u64": ct.c_uint64, "u8": ct.c_uint8, "i32":ct.c_int32, "f32":ct.c_float}
_EXPORT = re.compile(r'@export\("(deluge_\w+)"\)\s+pub fn \w+\(([^)]*)\)(?: -> (\w+))? \{')

def bind(lib, symbol, signature, ret):
    fn = getattr(lib, symbol)
    fn.restype = _TYPES.get(ret)
    args = []
    indices = set()
    for j, param in enumerate(signature.split(",")):
        name, kind = param.strip().split(": ")
        if kind[0] == "[":
            indices.add(j)
            dtype = _TYPES[kind[1:-1]]
            flags = ["C_CONTIGUOUS", "ALIGNED"]
            if name.startswith("mut "):
                flags.append("WRITEABLE")
            args.extend([np.ctypeslib.ndpointer(dtype=dtype, flags=flags), ct.c_size_t])
        else:
            args.append(_TYPES[kind])
    fn.argtypes = args
    trap = getattr(lib, "blood_last_trap_code", None)
    if trap is not None:
        trap.restype = ct.c_uint32
    def invoke(*values):
        passed = []
        for j, arg in enumerate(values):
            passed.append(arg)
            if j in indices:
                passed.append(arg.size)
        result = fn(*passed)
        if trap is not None:
            code = trap()
            if code:
                raise RuntimeError(f"Blood trap {code} in {symbol}")
        return result
    return invoke

class Kernels:
    def __init__(self):
        self.path = build()
        self.lib = ct.CDLL(str(self.path))
        for path in sorted(SRC.glob("[a-z]*.blood")):
            for symbol, signature, ret in _EXPORT.findall(path.read_text()):
                setattr(self, symbol.removeprefix("deluge_"), bind(self.lib, symbol, signature, ret))
