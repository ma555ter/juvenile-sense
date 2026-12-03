import ctypes
import os
from pathlib import Path

STATUS_PLAN_B    = 0x01
ERR_NULL_PTR     = 0x02
ERR_INVARIANT_24_21 = 0x04

class FractalNode(ctypes.Structure):
    _fields_ = [
        ("global_idx", ctypes.c_uint32),
        ("subsys_id", ctypes.c_uint32),
        ("local_168", ctypes.c_uint32),
        ("mod_24", ctypes.c_uint32),
        ("mod_21", ctypes.c_uint32),
        ("entropy_arrow", ctypes.c_uint32),
        ("entropy_delta", ctypes.c_uint32),
        ("plan_b_active", ctypes.c_uint32),
        ("error_mask", ctypes.c_uint32),
        ("scale_level", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32 * 6),
    ]

class Batch504(ctypes.Structure):
    _fields_ = [
        ("global_idx", ctypes.c_uint32 * 8),
        ("subsys_id", ctypes.c_uint32 * 8),
        ("local_168", ctypes.c_uint32 * 8),
        ("mod_24", ctypes.c_uint32 * 8),
        ("mod_21", ctypes.c_uint32 * 8),
        ("entropy_arrow", ctypes.c_uint32 * 8),
        ("entropy_delta", ctypes.c_uint32 * 8),
        ("plan_b_mask", ctypes.c_uint32 * 8),
        ("error_mask", ctypes.c_uint32 * 8),
    ]

def alloc_aligned_batch() -> tuple[Batch504, ctypes.Array]:
    """Выделяет Batch504, гарантированно выровненный по границе 32 байт для AVX2."""
    raw = ctypes.create_string_buffer(ctypes.sizeof(Batch504) + 32)
    addr = ctypes.addressof(raw)
    aligned_addr = (addr + 31) & ~31
    return Batch504.from_address(aligned_addr), raw

class JuvenileEngine:
    def __init__(self, lib_path: str | None = None):
        if lib_path is None:
            pkg_so = Path(__file__).resolve().parent / "libjuvenile_sense.so"
            dev_so = Path(__file__).resolve().parent.parent / "build" / "libjuvenile_sense.so"
            lib_path = str(pkg_so if pkg_so.exists() else dev_so)
        self.lib = ctypes.CDLL(lib_path)
        self.lib.step_fractal_node.argtypes = [ctypes.POINTER(FractalNode)]
        self.lib.step_fractal_node.restype = ctypes.c_uint32
        self.lib.step_batch_avx2.argtypes = [ctypes.POINTER(Batch504)]
        self.lib.step_batch_avx2.restype = None

    def step_node(self, node: FractalNode) -> int:
        return self.lib.step_fractal_node(ctypes.byref(node))

    def step_batch(self, batch: Batch504) -> None:
        self.lib.step_batch_avx2(ctypes.byref(batch))

if __name__ == "__main__":
    engine = JuvenileEngine()
    batch, _buf = alloc_aligned_batch()

    # Прогон 505 шагов с отражением от барьера 503
    for _ in range(505):
        engine.step_batch(batch)

    assert all(batch.error_mask[i] == 0 for i in range(8)), "Unexpected error on clean run"
    assert all(batch.entropy_arrow[i] == 1 for i in range(8)), "Entropy arrow failed to invert at 503"

    # Инъекция сбоя инварианта 24/21 в 3-й канал и проверка изоляции Plan B
    batch.mod_21[3] += 1
    engine.step_batch(batch)

    assert batch.error_mask[3] == (STATUS_PLAN_B | ERR_INVARIANT_24_21), f"Bad mask: {batch.error_mask[3]:#x}"
    assert batch.subsys_id[3] == 3, "Lane 3 did not switch to Plan B (subsys 3)"
    assert batch.error_mask[0] == 0 and batch.subsys_id[0] != 3, "Lane 0 contaminated!"
    print("[OK] Python ctypes <-> AVX2 differential check passed: lane isolation & Plan B verified.")
