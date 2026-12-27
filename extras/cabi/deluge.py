"""Zero-dependency Python ctypes SDK for libdeluge (Deluge + Optics C11 ABI).

Build the native library first:
    tools/blood build deluge.cabi --emit cdylib --emit-header .work/deluge.h -o .work/libdeluge.dylib

Example:
    from deluge import DelugeSolver
    sim = DelugeSolver(".work/libdeluge.dylib", width=0.4, depth=0.4, height=0.4, cell_h=0.06)
    xyz = sim.step(steps=4)
    ply_bytes = sim.extract_ply(xyz)
    rgb_bytes = sim.render_rgb8(xyz, width=64, height=48, sky_preset=2, denoise_passes=1)
"""

from __future__ import annotations

import ctypes as C
from pathlib import Path
from threading import Lock


class SimConfigC(C.Structure):
    _fields_ = [
        ("width", C.c_float),
        ("depth", C.c_float),
        ("height", C.c_float),
        ("cell_h", C.c_float),
        ("viscosity", C.c_float),
        ("dt", C.c_float),
        ("steps", C.c_uint32),
        ("transfer_mode", C.c_uint32),
    ]


class BoxC(C.Structure):
    _fields_ = [
        ("x", C.c_float),
        ("y", C.c_float),
        ("z", C.c_float),
        ("width", C.c_float),
        ("depth", C.c_float),
        ("height", C.c_float),
        ("vx", C.c_float),
        ("vy", C.c_float),
        ("vz", C.c_float),
    ]


class LiquidC(C.Structure):
    _fields_ = [
        ("ior", C.c_float),
        ("roughness", C.c_float),
        ("ext_r", C.c_float),
        ("ext_g", C.c_float),
        ("ext_b", C.c_float),
        ("ret_r", C.c_float),
        ("ret_g", C.c_float),
        ("ret_b", C.c_float),
    ]


class RenderConfigC(C.Structure):
    _fields_ = [
        ("width", C.c_uint32),
        ("height", C.c_uint32),
        ("samples", C.c_uint32),
        ("tonemap", C.c_uint32),
        ("samples_per_cell", C.c_float),
        ("cell_h", C.c_float),
        ("sky_preset", C.c_uint32),
        ("denoise_passes", C.c_uint32),
    ]


def _integer(name: str, value: int, minimum: int = 0, maximum: int = 0xFFFFFFFF) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or not minimum <= value <= maximum:
        raise ValueError(f"{name} must be an integer in [{minimum}, {maximum}]")
    return value


def _positions(xyz: list[float]) -> C.Array:
    if len(xyz) % 3:
        raise ValueError("xyz must contain complete triples")
    return (C.c_float * len(xyz))(*xyz)


class DelugeSolver:
    """Stateful CKP1 wrapper. Calls to step on one instance are serialized.

    A failed call leaves the last successful checkpoint intact. Do not edit
    the public configuration directly while an operation is running.
    """

    def __init__(
        self,
        lib_path: str | Path,
        *,
        width: float = 0.4,
        depth: float = 0.4,
        height: float = 0.4,
        cell_h: float = 0.08,
        viscosity: float = 0.001,
        dt: float = 0.005,
        transfer_mode: int = 2,
        initial_box: tuple[float, float, float, float, float, float] | None = None,
    ) -> None:
        self._lib = C.CDLL(str(lib_path))
        self._lock = Lock()
        self._lib.deluge_abi_version.argtypes = []
        self._lib.deluge_abi_version.restype = C.c_uint32
        self.abi_version = self._lib.deluge_abi_version()
        if self.abi_version != 0x01000000:
            raise RuntimeError(f"unsupported Deluge ABI 0x{self.abi_version:08x}")
        self._bind_signatures()
        _integer("transfer_mode", transfer_mode, maximum=2)
        self.cfg = SimConfigC(width, depth, height, cell_h, viscosity, dt, 1, transfer_mode)
        bx, by, bz, bw, bd, bh = initial_box or (0.0, depth * 0.35, height * 0.35, width * 0.55, depth * 0.45, height * 0.55)
        box = BoxC(bx, by, bz, bw, bd, bh, 0.0, 0.0, 0.0)
        capacity = 1 << 20
        while True:
            buf = (C.c_uint8 * capacity)()
            n = self._lib.deluge_checkpoint_create(C.byref(self.cfg), C.byref(box), buf, capacity)
            if n == -4 and capacity < 1 << 30:
                capacity *= 2
                continue
            if n <= 0 or n > capacity:
                raise RuntimeError(f"deluge_checkpoint_create failed with code {n}")
            self._checkpoint = C.string_at(buf, n)
            break

    def _bind_signatures(self) -> None:
        L = self._lib
        L.blood_last_trap_code.argtypes = []
        L.blood_last_trap_code.restype = C.c_int32
        L.blood_last_trap_msg.argtypes = []
        L.blood_last_trap_msg.restype = C.c_char_p
        L.deluge_checkpoint_create.argtypes = [C.POINTER(SimConfigC), C.POINTER(BoxC), C.POINTER(C.c_uint8), C.c_size_t]
        L.deluge_checkpoint_create.restype = C.c_int32
        L.deluge_checkpoint_step.argtypes = [
            C.POINTER(C.c_uint8), C.c_size_t,
            C.POINTER(SimConfigC),
            C.POINTER(C.c_uint8), C.c_size_t,
            C.POINTER(C.c_uint32), C.c_size_t,
            C.POINTER(C.c_float), C.c_size_t,
        ]
        L.deluge_checkpoint_step.restype = C.c_int32
        L.deluge_extract_ply.argtypes = [
            C.POINTER(C.c_float), C.c_size_t, C.c_float, C.c_float, C.POINTER(C.c_uint8), C.c_size_t
        ]
        L.deluge_extract_ply.restype = C.c_int32
        L.deluge_render_rgb8.argtypes = [
            C.POINTER(C.c_float), C.c_size_t, C.POINTER(RenderConfigC), C.POINTER(LiquidC), C.POINTER(C.c_uint8), C.c_size_t
        ]
        L.deluge_render_rgb8.restype = C.c_int32

        def check_trap(result, function, args):
            # Blood returns zero for a refused call, which is also the success
            # code for rendering and a legitimate empty marker count.
            if result == 0 and L.blood_last_trap_code():
                msg = (L.blood_last_trap_msg() or b"unknown trap").decode("utf-8", "replace")
                raise RuntimeError(f"{function.__name__} trapped: {msg}")
            return result

        for fn in (L.deluge_checkpoint_create, L.deluge_checkpoint_step,
                   L.deluge_extract_ply, L.deluge_render_rgb8):
            fn.errcheck = check_trap

    def step(self, steps: int = 1, max_particles: int | None = None) -> list[float]:
        """Advance CFL-limited substeps. An explicit particle limit is a hard cap."""
        _integer("steps", steps)
        if max_particles is not None:
            _integer("max_particles", max_particles)
        with self._lock:
            return self._step(steps, max_particles)

    def _step(self, steps: int, max_particles: int | None) -> list[float]:
        cfg = SimConfigC.from_buffer_copy(self.cfg)
        cfg.steps = steps
        checkpoint = self._checkpoint
        in_buf = (C.c_uint8 * len(checkpoint)).from_buffer_copy(checkpoint)
        capacity = max(2 * len(checkpoint), 1 << 20)
        # CKP1 stores at least 24 raw bytes per particle. Keep the first
        # request large enough even with an older, truncating 1.0 library.
        upper = (int.from_bytes(checkpoint[8:12], "little") - 68) // 24
        points = max(1, upper)
        out_len = (C.c_uint32 * 1)()
        while True:
            out_ckp = (C.c_uint8 * capacity)()
            out_xyz = (C.c_float * (3 * points))()
            count = self._lib.deluge_checkpoint_step(
                in_buf, len(in_buf), C.byref(cfg), out_ckp, capacity,
                out_len, 1, out_xyz, len(out_xyz)
            )
            if count == -4 and out_len[0] > capacity:
                capacity = out_len[0]
                continue
            if count == -6 and out_len[0] > points:
                points = out_len[0]
                continue
            if count < 0 or count > points or not 12 <= out_len[0] <= capacity:
                raise RuntimeError(f"deluge_checkpoint_step failed with code {count}")
            if max_particles is not None and count > max_particles:
                raise BufferError(f"need {count} particles, limit is {max_particles}")
            result = out_xyz[:3 * count]
            self._checkpoint = C.string_at(out_ckp, out_len[0])
            self.cfg.steps = steps
            return result

    def extract_ply(self, xyz: list[float], samples_per_cell: float = 1.0, max_bytes: int = 8 * 1024 * 1024) -> bytes:
        _integer("max_bytes", max_bytes, 1)
        arr = _positions(xyz)
        out = (C.c_uint8 * max_bytes)()
        n = self._lib.deluge_extract_ply(arr, len(xyz), self.cfg.cell_h, samples_per_cell, out, max_bytes)
        if n < 0:
            raise RuntimeError(f"deluge_extract_ply failed with code {n}")
        return C.string_at(out, n)

    def render_rgb8(
        self,
        xyz: list[float],
        width: int = 64,
        height: int = 48,
        samples: int = 1,
        tonemap: int = 3,
        samples_per_cell: float = 1.0,
        sky_preset: int = 2,
        denoise_passes: int = 1,
        liquid: LiquidC | None = None,
    ) -> bytes:
        _integer("width", width, 1)
        _integer("height", height, 1)
        _integer("samples", samples, 1)
        _integer("tonemap", tonemap, maximum=3)
        _integer("sky_preset", sky_preset, maximum=3)
        _integer("denoise_passes", denoise_passes, maximum=4)
        if width * height > 268435456:
            raise ValueError("image exceeds the renderer's pixel limit")
        arr = _positions(xyz)
        rcfg = RenderConfigC(width, height, samples, tonemap, samples_per_cell, self.cfg.cell_h, sky_preset, denoise_passes)
        liq = liquid or LiquidC(1.333, 0.04, 1.5, 0.4, 0.2, 0.0, 0.0, 0.0)
        out = (C.c_uint8 * (width * height * 3))()
        rc = self._lib.deluge_render_rgb8(arr, len(xyz), C.byref(rcfg), C.byref(liq), out, len(out))
        if rc != 0:
            raise RuntimeError(f"deluge_render_rgb8 failed with code {rc}")
        return bytes(out)
