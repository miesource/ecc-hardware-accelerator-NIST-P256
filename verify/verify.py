# Copyright 2025 M. I. E. ARDJOUNE
# SPDX-License-Identifier: Apache-2.0

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from python_model.ecc_fp import affine_ref, curve

from pynq import Overlay

REG_CONTROL = 0x00
REG_STATUS = 0x04
REG_K = 0x10
REG_PX = 0x30
REG_PY = 0x50
REG_QX = 0x70
REG_QY = 0x90

STATUS_DONE = 1 << 1
STATUS_INFINITY = 1 << 2

POLL_TIMEOUT_S = 1.0

def words_be(value, nwords=8, wordbits=32):
    mask = (1 << wordbits) - 1
    return [(value >> ((nwords - 1 - i) * wordbits)) & mask for i in range(nwords)]

def int_from_words_be(words, wordbits=32):
    value = 0
    for w in words:
        value = (value << wordbits) | w
    return value

def write_operand(dev, base_addr, value):
    for i, w in enumerate(words_be(value)):
        dev.write(base_addr + i * 4, w)

def read_operand(dev, base_addr):
    return int_from_words_be([dev.read(base_addr + i * 4) for i in range(8)])

def hw_scalar_mult(dev, k, px, py):
    write_operand(dev, REG_K, k)
    write_operand(dev, REG_PX, px)
    write_operand(dev, REG_PY, py)
    dev.write(REG_CONTROL, 1)

    deadline = time.monotonic() + POLL_TIMEOUT_S
    status = 0
    while time.monotonic() < deadline:
        status = dev.read(REG_STATUS)
        if status & STATUS_DONE:
            break
    else:
        raise TimeoutError(f"accelerator did not signal done within {POLL_TIMEOUT_S}s")

    if status & STATUS_INFINITY:
        return None
    return (read_operand(dev, REG_QX), read_operand(dev, REG_QY))

def affine_scalar_mult(k):
    g = affine_ref.AffinePoint(curve.GX, curve.GY)
    r = affine_ref.scalar_mult(k, g)
    return None if r.is_infinity() else (r.x, r.y)

def run(dev):
    passed = 0
    failed = 0

    def check(label, expected, actual):
        nonlocal passed, failed
        ok = expected == actual
        print(f"  [{'PASS' if ok else 'FAIL'}] {label}")
        if not ok:
            print(f"         expected: {expected}")
            print(f"         actual:   {actual}")
        if ok:
            passed += 1
        else:
            failed += 1

    print("== Known-answer vectors ==")

    check("k=1", (curve.GX, curve.GY),
          hw_scalar_mult(dev, 1, curve.GX, curve.GY))

    check("k=2",
          (0x7cf27b188d034f7e8a52380304b51ac3c08969e277f21b35a60b48fc47669978,
           0x07775510db8ed040293d9ac69f7430dbba7dade63ce982299e04b79d227873d1),
          hw_scalar_mult(dev, 2, curve.GX, curve.GY))

    check("k=5",
          (0x51590b7a515140d2d784c85608668fdfef8c82fd1f5be52421554a0dc3d033ed,
           0xe0c17da8904a727d8ae1bf36bf8a79260d012f00d4d80888d1d0bb44fda16da4),
          hw_scalar_mult(dev, 5, curve.GX, curve.GY))

    check("k=n-1",
          (curve.GX,
           0xb01cbd1c01e58065711814b583f061e9d431cca994cea1313449bf97c840ae0a),
          hw_scalar_mult(dev, curve.N - 1, curve.GX, curve.GY))

    check("k=n (point at infinity)", None,
          hw_scalar_mult(dev, curve.N, curve.GX, curve.GY))

    print()
    print("== Cross-checks against the independent Python reference model ==")
    for k in (3, 7, 12345, 0xA5A5A5A5A5A5A5A5A5A5A5A5):
        expected = affine_scalar_mult(k)
        actual = hw_scalar_mult(dev, k, curve.GX, curve.GY)
        check(f"k={hex(k)}", expected, actual)

    print()
    print(f"{passed} / {passed + failed} checks passed")
    return failed == 0

def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <bitstream.bit>")
        return 1

    bitfile = sys.argv[1]
    print(f"Loading overlay: {bitfile}")
    overlay = Overlay(bitfile)

    dev = overlay.accel_0

    ok = run(dev)
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main())
