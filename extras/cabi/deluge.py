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


class DelugeSolver:
    """Stateful, thread-safe Python wrapper backed by zstd CKP1 checkpoints."""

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
        self._bind_signatures()
        self.abi_version: int = int(self._lib.deluge_abi_version())
        self.cfg = SimConfigC(width, depth, height, cell_h, viscosity, dt, 1, transfer_mode)
        bx, by, bz, bw, bd, bh = initial_box or (0.0, depth * 0.35, height * 0.35, width * 0.55, depth * 0.45, height * 0.55)
        box = BoxC(bx, by, bz, bw, bd, bh, 0.0, 0.0, 0.0)
        buf = (C.c_uint8 * (1024 * 1024))()
        n = self._lib.deluge_checkpoint_create(C.byref(self.cfg), C.byref(box), buf, len(buf))
        if n <= 0:
            raise RuntimeError(f"deluge_checkpoint_create failed with code {n}")
        self._checkpoint = bytes(buf[:n])

    def _bind_signatures(self) -> None:
        L = self._lib
        L.deluge_abi_version.restype = C.c_uint32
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

    def step(self, steps: int = 1, max_particles: int = 65536) -> list[float]:
        self.cfg.steps = steps
        in_buf = (C.c_uint8 * len(self._checkpoint)).from_buffer_copy(self._checkpoint)
        out_ckp = (C.c_uint8 * max(2 * len(self._checkpoint), 1024 * 1024))()
        out_len = (C.c_uint32 * 1)()
        out_xyz = (C.c_float * (3 * max_particles))()
        count = self._lib.deluge_checkpoint_step(
            in_buf, len(in_buf), C.byref(self.cfg),
            out_ckp, len(out_ckp), out_len, 1, out_xyz, 3 * max_particles
        )
        if count < 0:
            raise RuntimeError(f"deluge_checkpoint_step failed with code {count}")
        self._checkpoint = bytes(out_ckp[: out_len[0]])
        return list(out_xyz[: 3 * count])

    def extract_ply(self, xyz: list[float], samples_per_cell: float = 1.0, max_bytes: int = 8 * 1024 * 1024) -> bytes:
        arr = (C.c_float * len(xyz))(*xyz)
        out = (C.c_uint8 * max_bytes)()
        n = self._lib.deluge_extract_ply(arr, len(xyz), self.cfg.cell_h, samples_per_cell, out, max_bytes)
        if n < 0:
            raise RuntimeError(f"deluge_extract_ply failed with code {n}")
        return bytes(out[:n])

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
        arr = (C.c_float * len(xyz))(*xyz)
        rcfg = RenderConfigC(width, height, samples, tonemap, samples_per_cell, self.cfg.cell_h, sky_preset, denoise_passes)
        liq = liquid or LiquidC(1.333, 0.04, 1.5, 0.4, 0.2, 0.0, 0.0, 0.0)
        out = (C.c_uint8 * (width * height * 3))()
        rc = self._lib.deluge_render_rgb8(arr, len(xyz), C.byref(rcfg), C.byref(liq), out, len(out))
        if rc != 0:
            raise RuntimeError(f"deluge_render_rgb8 failed with code {rc}")
        return bytes(out)
