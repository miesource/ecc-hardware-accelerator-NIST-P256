
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY ecc_scalar_mult_ct IS
    PORT (
        clk    : IN  STD_LOGIC;
        rst_n  : IN  STD_LOGIC;
        start  : IN  STD_LOGIC;
        k_in   : IN  UNSIGNED(W-1 DOWNTO 0);
        px_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        py_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        busy   : OUT STD_LOGIC;
        done   : OUT STD_LOGIC;
        result_is_infinity : OUT STD_LOGIC;
        qx_out : OUT UNSIGNED(W-1 DOWNTO 0);
        qy_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY ecc_scalar_mult_ct;

ARCHITECTURE rtl OF ecc_scalar_mult_ct IS

    TYPE state_t IS (
        IDLE,
        ROUND_START, ROUND_WAIT, ROUND_LATCH,
        NEXT_BIT,
        CONV_INV_START, CONV_INV_WAIT,
        CONV_MUL1_WAIT, CONV_MUL2_WAIT, CONV_MUL3_WAIT, CONV_MUL4_WAIT,
        DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL k_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL bit_idx : INTEGER RANGE 0 TO W-1;
    SIGNAL bit_val : STD_LOGIC;

    SIGNAL r0_x, r0_y, r0_z : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL r1_x, r1_y, r1_z : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL dbl_in_x, dbl_in_y, dbl_in_z : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL pa_start, pa_busy, pa_done : STD_LOGIC;
    SIGNAL pa_x3, pa_y3, pa_z3 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL pd_start, pd_busy, pd_done : STD_LOGIC;
    SIGNAL pd_x3, pd_y3, pd_z3 : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL pa_seen, pd_seen : STD_LOGIC;

    SIGNAL zinv_r, zinv2_r, zinv3_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL inv_start, inv_busy, inv_done : STD_LOGIC;
    SIGNAL inv_out : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL mul_a, mul_b, mul_product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL mul_busy, mul_done : STD_LOGIC;

    CONSTANT ZERO : UNSIGNED(W-1 DOWNTO 0) := (OTHERS => '0');
    CONSTANT ONE  : UNSIGNED(W-1 DOWNTO 0) := TO_UNSIGNED(1, W);

BEGIN

    dbl_in_x <= r1_x WHEN bit_val = '1' ELSE r0_x;
    dbl_in_y <= r1_y WHEN bit_val = '1' ELSE r0_y;
    dbl_in_z <= r1_z WHEN bit_val = '1' ELSE r0_z;

    PA : ENTITY work.jac_point_add_general
        PORT MAP (clk, rst_n, pa_start, r0_x, r0_y, r0_z, r1_x, r1_y, r1_z,
                    pa_busy, pa_done, pa_x3, pa_y3, pa_z3);

    PD : ENTITY work.jac_point_double_par
        PORT MAP (clk, rst_n, pd_start, dbl_in_x, dbl_in_y, dbl_in_z,
                    pd_busy, pd_done, pd_x3, pd_y3, pd_z3);

    INV : ENTITY work.fp_inverse
        PORT MAP (clk, rst_n, inv_start, r0_z, inv_busy, inv_done, inv_out);

    MULT : ENTITY work.fp_mult_interleaved
        PORT MAP (clk, rst_n, m_start, mul_a, mul_b, mul_busy, mul_done, mul_product);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            k_r <= ZERO; bit_idx <= 0; bit_val <= '0';
            r0_x <= ZERO; r0_y <= ZERO; r0_z <= ZERO;
            r1_x <= ZERO; r1_y <= ZERO; r1_z <= ZERO;
            pa_start <= '0'; pd_start <= '0'; pa_seen <= '0'; pd_seen <= '0';
            inv_start <= '0'; m_start <= '0';
            mul_a <= ZERO; mul_b <= ZERO;
            zinv_r <= ZERO; zinv2_r <= ZERO; zinv3_r <= ZERO;
            done <= '0'; result_is_infinity <= '0';
            qx_out <= ZERO; qy_out <= ZERO;
        ELSIF RISING_EDGE(clk) THEN
            pa_start <= '0'; pd_start <= '0'; inv_start <= '0'; m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        k_r <= k_in;
                        r0_x <= ONE; r0_y <= ONE; r0_z <= ZERO;
                        r1_x <= px_in; r1_y <= py_in; r1_z <= ONE;
                        bit_idx <= W - 1;
                        result_is_infinity <= '0';
                        state <= ROUND_START;
                    END IF;

                WHEN ROUND_START =>
                    bit_val <= k_r(bit_idx);
                    pa_start <= '1';
                    pd_start <= '1';
                    pa_seen <= '0';
                    pd_seen <= '0';
                    state <= ROUND_WAIT;

                WHEN ROUND_WAIT =>
                    IF pa_done = '1' THEN
                        pa_seen <= '1';
                    END IF;
                    IF pd_done = '1' THEN
                        pd_seen <= '1';
                    END IF;
                    IF (pa_seen = '1' OR pa_done = '1') AND (pd_seen = '1' OR pd_done = '1') THEN
                        state <= ROUND_LATCH;
                    END IF;

                WHEN ROUND_LATCH =>
                    IF bit_val = '1' THEN
                        r0_x <= pa_x3; r0_y <= pa_y3; r0_z <= pa_z3;
                        r1_x <= pd_x3; r1_y <= pd_y3; r1_z <= pd_z3;
                    ELSE
                        r0_x <= pd_x3; r0_y <= pd_y3; r0_z <= pd_z3;
                        r1_x <= pa_x3; r1_y <= pa_y3; r1_z <= pa_z3;
                    END IF;
                    state <= NEXT_BIT;

                WHEN NEXT_BIT =>
                    IF bit_idx = 0 THEN
                        state <= CONV_INV_START;
                    ELSE
                        bit_idx <= bit_idx - 1;
                        state <= ROUND_START;
                    END IF;

                WHEN CONV_INV_START =>
                    IF r0_z = ZERO THEN
                        result_is_infinity <= '1';
                        state <= DONE_ST;
                    ELSE
                        inv_start <= '1';
                        state <= CONV_INV_WAIT;
                    END IF;

                WHEN CONV_INV_WAIT =>
                    IF inv_done = '1' THEN
                        zinv_r <= inv_out;
                        mul_a <= inv_out; mul_b <= inv_out; m_start <= '1';
                        state <= CONV_MUL1_WAIT;
                    END IF;

                WHEN CONV_MUL1_WAIT =>
                    IF mul_done = '1' THEN
                        zinv2_r <= mul_product;
                        mul_a <= mul_product; mul_b <= zinv_r; m_start <= '1';
                        state <= CONV_MUL2_WAIT;
                    END IF;

                WHEN CONV_MUL2_WAIT =>
                    IF mul_done = '1' THEN
                        zinv3_r <= mul_product;
                        mul_a <= r0_x; mul_b <= zinv2_r; m_start <= '1';
                        state <= CONV_MUL3_WAIT;
                    END IF;

                WHEN CONV_MUL3_WAIT =>
                    IF mul_done = '1' THEN
                        qx_out <= mul_product;
                        mul_a <= r0_y; mul_b <= zinv3_r; m_start <= '1';
                        state <= CONV_MUL4_WAIT;
                    END IF;

                WHEN CONV_MUL4_WAIT =>
                    IF mul_done = '1' THEN
                        qy_out <= mul_product;
                        state <= DONE_ST;
                    END IF;

                WHEN DONE_ST =>
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

