
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_add_general IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        x1_in, y1_in, z1_in : IN  UNSIGNED(W-1 DOWNTO 0);
        x2_in, y2_in, z2_in : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        x3_out, y3_out, z3_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY jac_point_add_general;

ARCHITECTURE rtl OF jac_point_add_general IS

    TYPE state_t IS (
        IDLE, BATCH0_WAIT, SETTLE0,
        BATCH1_WAIT, SETTLE1, SETTLE1B,
        BATCH2_WAIT, SETTLE2, SETTLE2B,
        BATCH3_WAIT, SETTLE3, SETTLE3B, SETTLE4,
        BATCH4_WAIT, SETTLE5,
        OUT_ST, DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL x1_r, y1_r, z1_r, x2_r, y2_r, z2_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL z1z1_r, z2z2_r, zzsq_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL u1_r, u2_r, z2cubed_r, z1cubed_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL s1_r, s2_r, i_r, z3_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL j_r, v_r, rsq_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL y3a_r, y3b_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_r, y3_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL zdiff1_r, h_comb_r, r_partial_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_partial_r, two_v_r, y3b_double_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL m0a, m0b, m0p, m1a, m1b, m1p, m2a, m2b, m2p, m3a, m3b, m3p : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL m_busy0, m_done0, m_busy1, m_done1, m_busy2, m_done2, m_busy3, m_done3 : STD_LOGIC;

    SIGNAL z1_plus_z2 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL h_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL h_double : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL zdiff1, zdiff_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL r_partial, r_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_partial, x3_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL v_minus_x3 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL y3b_double : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL y3_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL two_v : UNSIGNED(W-1 DOWNTO 0);

    CONSTANT ZERO : UNSIGNED(W-1 DOWNTO 0) := (OTHERS => '0');

BEGIN

    MULT0 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m0a, m0b, m_busy0, m_done0, m0p);
    MULT1 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m1a, m1b, m_busy1, m_done1, m1p);
    MULT2 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m2a, m2b, m_busy2, m_done2, m2p);
    MULT3 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m3a, m3b, m_busy3, m_done3, m3p);

    ADD_Z1_PLUS_Z2 : ENTITY work.fp_mod_add PORT MAP (z1_in, z2_in, z1_plus_z2);

    SUB_H       : ENTITY work.fp_mod_sub PORT MAP (u2_r, u1_r, h_comb);
    ADD_H_DBL   : ENTITY work.fp_mod_add PORT MAP (h_comb_r, h_comb_r, h_double);

    SUB_ZDIFF1  : ENTITY work.fp_mod_sub PORT MAP (zzsq_r, z1z1_r, zdiff1);
    SUB_ZDIFF   : ENTITY work.fp_mod_sub PORT MAP (zdiff1_r, z2z2_r, zdiff_comb);

    SUB_R_PART  : ENTITY work.fp_mod_sub PORT MAP (s2_r, s1_r, r_partial);
    ADD_R       : ENTITY work.fp_mod_add PORT MAP (r_partial_r, r_partial_r, r_comb);

    ADD_TWO_V   : ENTITY work.fp_mod_add PORT MAP (v_r, v_r, two_v);
    SUB_X3_PART : ENTITY work.fp_mod_sub PORT MAP (rsq_r, j_r, x3_partial);
    SUB_X3      : ENTITY work.fp_mod_sub PORT MAP (x3_partial_r, two_v_r, x3_comb);

    SUB_V_X3    : ENTITY work.fp_mod_sub PORT MAP (v_r, x3_r, v_minus_x3);

    ADD_Y3B_DBL : ENTITY work.fp_mod_add PORT MAP (y3b_r, y3b_r, y3b_double);
    SUB_Y3      : ENTITY work.fp_mod_sub PORT MAP (y3a_r, y3b_double_r, y3_comb);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            x1_r <= ZERO; y1_r <= ZERO; z1_r <= ZERO;
            x2_r <= ZERO; y2_r <= ZERO; z2_r <= ZERO;
            z1z1_r <= ZERO; z2z2_r <= ZERO; zzsq_r <= ZERO;
            u1_r <= ZERO; u2_r <= ZERO; z2cubed_r <= ZERO; z1cubed_r <= ZERO;
            s1_r <= ZERO; s2_r <= ZERO; i_r <= ZERO; z3_r <= ZERO;
            j_r <= ZERO; v_r <= ZERO; rsq_r <= ZERO;
            y3a_r <= ZERO; y3b_r <= ZERO; x3_r <= ZERO; y3_r <= ZERO;
            zdiff1_r <= ZERO; h_comb_r <= ZERO; r_partial_r <= ZERO;
            x3_partial_r <= ZERO; two_v_r <= ZERO; y3b_double_r <= ZERO;
            m_start <= '0';
            m0a <= ZERO; m0b <= ZERO; m1a <= ZERO; m1b <= ZERO;
            m2a <= ZERO; m2b <= ZERO; m3a <= ZERO; m3b <= ZERO;
            done <= '0';
            x3_out <= ZERO; y3_out <= ZERO; z3_out <= ZERO;
        ELSIF RISING_EDGE(clk) THEN
            m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        x1_r <= x1_in; y1_r <= y1_in; z1_r <= z1_in;
                        x2_r <= x2_in; y2_r <= y2_in; z2_r <= z2_in;
                        m0a <= z1_in; m0b <= z1_in;
                        m1a <= z2_in; m1b <= z2_in;
                        m2a <= z1_plus_z2; m2b <= z1_plus_z2;
                        m3a <= ZERO; m3b <= ZERO;
                        m_start <= '1';
                        state <= BATCH0_WAIT;
                    END IF;

                WHEN BATCH0_WAIT =>
                    IF m_done0 = '1' THEN
                        z1z1_r <= m0p; z2z2_r <= m1p; zzsq_r <= m2p;
                        state <= SETTLE0;
                    END IF;

                WHEN SETTLE0 =>
                    m0a <= x1_r; m0b <= z2z2_r;
                    m1a <= x2_r; m1b <= z1z1_r;
                    m2a <= z2_r; m2b <= z2z2_r;
                    m3a <= z1_r; m3b <= z1z1_r;
                    zdiff1_r <= zdiff1;
                    m_start <= '1';
                    state <= BATCH1_WAIT;

                WHEN BATCH1_WAIT =>
                    IF m_done0 = '1' THEN
                        u1_r <= m0p; u2_r <= m1p; z2cubed_r <= m2p; z1cubed_r <= m3p;
                        state <= SETTLE1;
                    END IF;

                WHEN SETTLE1 =>
                    h_comb_r <= h_comb;
                    state <= SETTLE1B;

                WHEN SETTLE1B =>
                    m0a <= y1_r; m0b <= z2cubed_r;
                    m1a <= y2_r; m1b <= z1cubed_r;
                    m2a <= h_double; m2b <= h_double;
                    m3a <= zdiff_comb; m3b <= h_comb_r;
                    m_start <= '1';
                    state <= BATCH2_WAIT;

                WHEN BATCH2_WAIT =>
                    IF m_done0 = '1' THEN
                        s1_r <= m0p; s2_r <= m1p; i_r <= m2p; z3_r <= m3p;
                        state <= SETTLE2;
                    END IF;

                WHEN SETTLE2 =>
                    m0a <= h_comb; m0b <= i_r;
                    m1a <= u1_r; m1b <= i_r;
                    r_partial_r <= r_partial;
                    state <= SETTLE2B;

                WHEN SETTLE2B =>
                    m2a <= r_comb; m2b <= r_comb;
                    m3a <= ZERO; m3b <= ZERO;
                    m_start <= '1';
                    state <= BATCH3_WAIT;

                WHEN BATCH3_WAIT =>
                    IF m_done0 = '1' THEN
                        j_r <= m0p; v_r <= m1p; rsq_r <= m2p;
                        state <= SETTLE3;
                    END IF;

                WHEN SETTLE3 =>
                    x3_partial_r <= x3_partial;
                    two_v_r <= two_v;
                    state <= SETTLE3B;

                WHEN SETTLE3B =>
                    x3_r <= x3_comb;
                    state <= SETTLE4;

                WHEN SETTLE4 =>
                    m0a <= r_comb; m0b <= v_minus_x3;
                    m1a <= s1_r; m1b <= j_r;
                    m2a <= ZERO; m2b <= ZERO;
                    m3a <= ZERO; m3b <= ZERO;
                    m_start <= '1';
                    state <= BATCH4_WAIT;

                WHEN BATCH4_WAIT =>
                    IF m_done0 = '1' THEN
                        y3a_r <= m0p; y3b_r <= m1p;
                        state <= SETTLE5;
                    END IF;

                WHEN SETTLE5 =>
                    y3b_double_r <= y3b_double;
                    state <= OUT_ST;

                WHEN OUT_ST =>
                    y3_r <= y3_comb;
                    x3_out <= x3_r; z3_out <= z3_r;
                    state <= DONE_ST;

                WHEN DONE_ST =>
                    IF z1_r = ZERO THEN
                        x3_out <= x2_r; y3_out <= y2_r; z3_out <= z2_r;
                    ELSIF z2_r = ZERO THEN
                        x3_out <= x1_r; y3_out <= y1_r; z3_out <= z1_r;
                    ELSE
                        y3_out <= y3_r;
                    END IF;
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

