# Copyright 2025 M. I. E. ARDJOUNE
# SPDX-License-Identifier: Apache-2.0


from __future__ import annotations
from dataclasses import dataclass
from typing import Optional

from .fp import fp_add, fp_sub, fp_mul, fp_square, fp_div
from . import curve

@dataclass(frozen=True)
class AffinePoint:
    x: Optional[int]
    y: Optional[int]

    @staticmethod
    def infinity() -> "AffinePoint":
        return AffinePoint(None, None)

    def is_infinity(self) -> bool:
        return self.x is None

O = AffinePoint.infinity()

def is_on_curve(p: AffinePoint, a: int = curve.A, b: int = curve.B) -> bool:
    if p.is_infinity():
        return True
    x, y = p.x, p.y
    lhs = fp_square(y)
    rhs = fp_add(fp_add(fp_mul(fp_square(x), x), fp_mul(a, x)), b)
    return lhs == rhs

def negate(p: AffinePoint) -> AffinePoint:
    if p.is_infinity():
        return p
    return AffinePoint(p.x, fp_sub(0, p.y))

def add(p: AffinePoint, q: AffinePoint, a: int = curve.A) -> AffinePoint:
    if p.is_infinity():
        return q
    if q.is_infinity():
        return p
    if p.x == q.x and fp_add(p.y, q.y) == 0:
        return O
    if p == q:
        return double(p, a)

    lam = fp_div(fp_sub(q.y, p.y), fp_sub(q.x, p.x))
    x3 = fp_sub(fp_sub(fp_square(lam), p.x), q.x)
    y3 = fp_sub(fp_mul(lam, fp_sub(p.x, x3)), p.y)
    return AffinePoint(x3, y3)

def double(p: AffinePoint, a: int = curve.A) -> AffinePoint:
    if p.is_infinity():
        return p
    if p.y == 0:
        return O

    lam = fp_div(fp_add(fp_mul(3, fp_square(p.x)), a), fp_add(p.y, p.y))
    x3 = fp_sub(fp_square(lam), fp_add(p.x, p.x))
    y3 = fp_sub(fp_mul(lam, fp_sub(p.x, x3)), p.y)
    return AffinePoint(x3, y3)

def scalar_mult(k: int, p: AffinePoint, a: int = curve.A) -> AffinePoint:
    if k == 0 or p.is_infinity():
        return O
    if k < 0:
        return scalar_mult(-k, negate(p), a)

    result = O
    addend = p
    while k:
        if k & 1:
            result = add(result, addend, a)
        addend = double(addend, a)
        k >>= 1
    return result

