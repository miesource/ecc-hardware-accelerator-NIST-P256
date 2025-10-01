
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_add IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        x1_in, y1_in : IN  UNSIGNED(W-1 DOWNTO 0);
        x2_in, y2_in, z2_in : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        x3_out, y3_out, z3_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY jac_point_add;

ARCHITECTURE rtl OF jac_point_add IS

    TYPE state_t IS (
        IDLE,
        M1_WAIT, M2_WAIT, M3_WAIT, M4_WAIT,
        SETTLE_T5T6,
        M5_WAIT, M6_WAIT, M7_WAIT, M8_WAIT,
        SETTLE_X3, SETTLE_TERM,
        M9_WAIT, M10_WAIT, M11_WAIT,
        SETTLE_Y3, OUT_ST, DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL x1_r, y1_r, x2_r, y2_r, z2_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL t1_r, t2_r, t3_r, t4_r, t5_r, t6_r, t7_r, t8_r, t9_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL t6sq_r, x3_r, y3_part1_r, y3_part2_r, z3_r, y3_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL mul_a, mul_b, mul_product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL mul_busy, mul_done : STD_LOGIC;

    SIGNAL t5_comb, t6_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL t9_double : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL t6sq_minus_t8, x3_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL term_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL y3_comb : UNSIGNED(W-1 DOWNTO 0);

BEGIN

    MULT : ENTITY work.fp_mult_interleaved
        PORT MAP (clk, rst_n, m_start, mul_a, mul_b, mul_busy, mul_done, mul_product);

    SUB_T5 : ENTITY work.fp_mod_sub PORT MAP (t3_r, x2_r, t5_comb);
    SUB_T6 : ENTITY work.fp_mod_sub PORT MAP (t4_r, y2_r, t6_comb);

    ADD_T9_DOUBLE : ENTITY work.fp_mod_add PORT MAP (t9_r, t9_r, t9_double);
    SUB_T6SQ_T8   : ENTITY work.fp_mod_sub PORT MAP (t6sq_r, t8_r, t6sq_minus_t8);
    SUB_X3        : ENTITY work.fp_mod_sub PORT MAP (t6sq_minus_t8, t9_double, x3_comb);

    SUB_TERM : ENTITY work.fp_mod_sub PORT MAP (t9_r, x3_r, term_comb);

    SUB_Y3 : ENTITY work.fp_mod_sub PORT MAP (y3_part1_r, y3_part2_r, y3_comb);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            x1_r <= (OTHERS => '0'); y1_r <= (OTHERS => '0');
            x2_r <= (OTHERS => '0'); y2_r <= (OTHERS => '0'); z2_r <= (OTHERS => '0');
            t1_r <= (OTHERS => '0'); t2_r <= (OTHERS => '0'); t3_r <= (OTHERS => '0');
            t4_r <= (OTHERS => '0'); t5_r <= (OTHERS => '0'); t6_r <= (OTHERS => '0');
            t7_r <= (OTHERS => '0'); t8_r <= (OTHERS => '0'); t9_r <= (OTHERS => '0');
            t6sq_r <= (OTHERS => '0'); x3_r <= (OTHERS => '0');
            y3_part1_r <= (OTHERS => '0'); y3_part2_r <= (OTHERS => '0');
            z3_r <= (OTHERS => '0'); y3_r <= (OTHERS => '0');
            m_start <= '0'; mul_a <= (OTHERS => '0'); mul_b <= (OTHERS => '0');
            done <= '0';
            x3_out <= (OTHERS => '0'); y3_out <= (OTHERS => '0'); z3_out <= (OTHERS => '0');
        ELSIF RISING_EDGE(clk) THEN
            m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        x1_r <= x1_in; y1_r <= y1_in;
                        x2_r <= x2_in; y2_r <= y2_in; z2_r <= z2_in;
                        mul_a <= z2_in; mul_b <= z2_in; m_start <= '1';
                        state <= M1_WAIT;
                    END IF;

                WHEN M1_WAIT =>
                    IF mul_done = '1' THEN
                        t1_r <= mul_product;
                        mul_a <= mul_product; mul_b <= z2_r; m_start <= '1';
                        state <= M2_WAIT;
                    END IF;

                WHEN M2_WAIT =>
                    IF mul_done = '1' THEN
                        t2_r <= mul_product;
                        mul_a <= x1_r; mul_b <= t1_r; m_start <= '1';
                        state <= M3_WAIT;
                    END IF;

                WHEN M3_WAIT =>
                    IF mul_done = '1' THEN
                        t3_r <= mul_product;
                        mul_a <= y1_r; mul_b <= t2_r; m_start <= '1';
                        state <= M4_WAIT;
                    END IF;

                WHEN M4_WAIT =>
                    IF mul_done = '1' THEN
                        t4_r <= mul_product;
                        state <= SETTLE_T5T6;
                    END IF;

                WHEN SETTLE_T5T6 =>
                    t5_r <= t5_comb;
                    t6_r <= t6_comb;
                    mul_a <= t5_comb; mul_b <= t5_comb; m_start <= '1';
                    state <= M5_WAIT;

                WHEN M5_WAIT =>
                    IF mul_done = '1' THEN
                        t7_r <= mul_product;
                        mul_a <= t5_r; mul_b <= mul_product; m_start <= '1';
                        state <= M6_WAIT;
                    END IF;

                WHEN M6_WAIT =>
                    IF mul_done = '1' THEN
                        t8_r <= mul_product;
                        mul_a <= x2_r; mul_b <= t7_r; m_start <= '1';
                        state <= M7_WAIT;
                    END IF;

                WHEN M7_WAIT =>
                    IF mul_done = '1' THEN
                        t9_r <= mul_product;
                        mul_a <= t6_r; mul_b <= t6_r; m_start <= '1';
                        state <= M8_WAIT;
                    END IF;

                WHEN M8_WAIT =>
                    IF mul_done = '1' THEN
                        t6sq_r <= mul_product;
                        state <= SETTLE_X3;
                    END IF;

                WHEN SETTLE_X3 =>
                    x3_r <= x3_comb;
                    state <= SETTLE_TERM;

                WHEN SETTLE_TERM =>
                    mul_a <= t6_r; mul_b <= term_comb; m_start <= '1';
                    state <= M9_WAIT;

                WHEN M9_WAIT =>
                    IF mul_done = '1' THEN
                        y3_part1_r <= mul_product;
                        mul_a <= y2_r; mul_b <= t8_r; m_start <= '1';
                        state <= M10_WAIT;
                    END IF;

                WHEN M10_WAIT =>
                    IF mul_done = '1' THEN
                        y3_part2_r <= mul_product;
                        mul_a <= z2_r; mul_b <= t5_r; m_start <= '1';
                        state <= M11_WAIT;
                    END IF;

                WHEN M11_WAIT =>
                    IF mul_done = '1' THEN
                        z3_r <= mul_product;
                        state <= SETTLE_Y3;
                    END IF;

                WHEN SETTLE_Y3 =>
                    y3_r <= y3_comb;
                    state <= OUT_ST;

                WHEN OUT_ST =>
                    x3_out <= x3_r; y3_out <= y3_r; z3_out <= z3_r;
                    state <= DONE_ST;

                WHEN DONE_ST =>
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

