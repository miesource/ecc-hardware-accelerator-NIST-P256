# Copyright 2025 M. I. E. ARDJOUNE
# SPDX-License-Identifier: Apache-2.0

from __future__ import annotations
from dataclasses import dataclass

from .fp import fp_add, fp_sub, fp_mul, fp_square, fp_inv
from . import curve
from .affine_ref import AffinePoint

@dataclass(frozen=True)
class JacobianPoint:
    X: int
    Y: int
    Z: int

    @staticmethod
    def infinity() -> "JacobianPoint":
        return JacobianPoint(1, 1, 0)

    def is_infinity(self) -> bool:
        return self.Z == 0

def to_jacobian(p: AffinePoint) -> JacobianPoint:
    if p.is_infinity():
        return JacobianPoint.infinity()
    return JacobianPoint(p.x, p.y, 1)

def to_affine(p: JacobianPoint) -> AffinePoint:
    if p.is_infinity():
        return AffinePoint.infinity()
    if p.Z == 1:
        return AffinePoint(p.X, p.Y)
    z_inv = fp_inv(p.Z)
    z_inv2 = fp_square(z_inv)
    z_inv3 = fp_mul(z_inv2, z_inv)
    x = fp_mul(p.X, z_inv2)
    y = fp_mul(p.Y, z_inv3)
    return AffinePoint(x, y)

def jac_double(p: JacobianPoint, a: int = curve.A) -> JacobianPoint:
    if p.is_infinity():
        return p
    if a != (curve.A):
        raise ValueError("jac_double only implements the a=-3 shortcut")

    X1, Y1, Z1 = p.X, p.Y, p.Z

    delta = fp_square(Z1)
    gamma = fp_square(Y1)
    beta = fp_mul(X1, gamma)
    alpha = fp_mul(3, fp_mul(fp_sub(X1, delta), fp_add(X1, delta)))
    X3 = fp_sub(fp_square(alpha), fp_mul(8, beta))
    Z3 = fp_sub(fp_sub(fp_square(fp_add(Y1, Z1)), gamma), delta)
    Y3 = fp_sub(fp_mul(alpha, fp_sub(fp_mul(4, beta), X3)), fp_mul(8, fp_square(gamma)))

    return JacobianPoint(X3, Y3, Z3)

def jac_add_mixed(q: JacobianPoint, p_fixed: AffinePoint) -> JacobianPoint:
    if q.is_infinity():
        return to_jacobian(p_fixed)
    if p_fixed.is_infinity():
        return q

    X2, Y2, Z2 = q.X, q.Y, q.Z
    X1, Y1 = p_fixed.x, p_fixed.y

    t1 = fp_square(Z2)
    t2 = fp_mul(t1, Z2)
    t3 = fp_mul(X1, t1)
    t4 = fp_mul(Y1, t2)
    t5 = fp_sub(t3, X2)
    t6 = fp_sub(t4, Y2)

    if t5 == 0:
        if t6 == 0:
            return jac_double(q)
        return JacobianPoint.infinity()

    t7 = fp_square(t5)
    t8 = fp_mul(t5, t7)
    t9 = fp_mul(X2, t7)
    X3 = fp_sub(fp_sub(fp_square(t6), t8), fp_mul(2, t9))
    Y3 = fp_sub(fp_mul(t6, fp_sub(t9, X3)), fp_mul(Y2, t8))
    Z3 = fp_mul(Z2, t5)

    return JacobianPoint(X3, Y3, Z3)

def scalar_mult(k: int, p: AffinePoint) -> AffinePoint:
    if k == 0 or p.is_infinity():
        return AffinePoint.infinity()
    if k < 0:
        from .affine_ref import negate

        return scalar_mult(-k, negate(p))

    acc = JacobianPoint.infinity()
    for bit in bin(k)[2:]:
        acc = jac_double(acc)
        if bit == "1":
            acc = jac_add_mixed(acc, p)
    return to_affine(acc)

