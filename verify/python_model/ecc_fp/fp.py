
# Copyright 2025 M. I. E. ARDJOUNE
# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations

P = 0xFFFFFFFF00000001000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFF

def fp_add(a: int, b: int, p: int = P) -> int:
    return (a + b) % p

def fp_sub(a: int, b: int, p: int = P) -> int:
    return (a - b) % p

def fp_mul(a: int, b: int, p: int = P) -> int:

    acc = 0
    for bit in bin(a)[2:]:
        acc = fp_add(acc, acc, p)
        if bit == "1":
            acc = fp_add(acc, b, p)
    return acc

def fp_square(a: int, p: int = P) -> int:

    return fp_mul(a, a, p)

def fp_pow(a: int, e: int, p: int = P) -> int:

    if e < 0:
        raise ValueError("negative exponent")
    result = 1
    for bit in bin(e)[2:]:
        result = fp_square(result, p)
        if bit == "1":
            result = fp_mul(result, a, p)
    return result

def fp_inv(a: int, p: int = P) -> int:
    if a % p == 0:
        raise ZeroDivisionError("division by zero in GF(p)")
    return fp_pow(a, p - 2, p)

def fp_div(a: int, b: int, p: int = P) -> int:
    return fp_mul(a, fp_inv(b, p), p)

def to_hex(a: int, nbits: int = 256) -> str:
    return format(a, "0%dx" % ((nbits + 3) // 4))

def from_hex(s: str) -> int:
    return int(s, 16)

