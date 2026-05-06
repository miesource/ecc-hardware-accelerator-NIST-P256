
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_double_par IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        x1_in, y1_in, z1_in : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        x3_out, y3_out, z3_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY jac_point_double_par;

ARCHITECTURE rtl OF jac_point_double_par IS

    TYPE state_t IS (
        IDLE, BATCH0_WAIT, SETTLE0,
        BATCH1_WAIT, SETTLE_ALPHA_PRE, SETTLE_ALPHA,
        BATCH2_WAIT, SETTLE_X3, SETTLE_TERM,
        BATCH3_WAIT, SETTLE_Y3,
        OUT_ST, DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL x1_r, y1_r, z1_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL delta_r, gamma_r, yzsq_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta_r, prod_r, gammasq_r, alpha_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL alphasq_r, alphaterm_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta4_r, gamma4_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL prod2_r, beta2_r, gamma2_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta8_r, gamma8_r, z3_partial_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_r, y3_r, z3_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL m0a, m0b, m0p, m1a, m1b, m1p, m2a, m2b, m2p, m3a, m3b, m3p : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL m_busy0, m_done0, m_busy1, m_done1, m_busy2, m_done2, m_busy3, m_done3 : STD_LOGIC;

    SIGNAL x1_plus_delta, x1_minus_delta : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL yz_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL prod2, alpha_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta2, beta4, beta8 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_comb, term_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL gamma2, gamma4, gamma8 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL y3_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL z3_partial, z3_comb : UNSIGNED(W-1 DOWNTO 0);

    CONSTANT ZERO : UNSIGNED(W-1 DOWNTO 0) := (OTHERS => '0');

BEGIN

    MULT0 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m0a, m0b, m_busy0, m_done0, m0p);
    MULT1 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m1a, m1b, m_busy1, m_done1, m1p);
    MULT2 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m2a, m2b, m_busy2, m_done2, m2p);
    MULT3 : ENTITY work.fp_mult_interleaved PORT MAP (clk, rst_n, m_start, m3a, m3b, m_busy3, m_done3, m3p);

    ADD_X1_PLUS_DELTA  : ENTITY work.fp_mod_add PORT MAP (x1_r, delta_r, x1_plus_delta);
    SUB_X1_MINUS_DELTA : ENTITY work.fp_mod_sub PORT MAP (x1_r, delta_r, x1_minus_delta);
    ADD_YZ             : ENTITY work.fp_mod_add PORT MAP (y1_r, z1_r, yz_comb);

    ADD_PROD2 : ENTITY work.fp_mod_add PORT MAP (prod_r, prod_r, prod2);
    ADD_ALPHA : ENTITY work.fp_mod_add PORT MAP (prod2_r, prod_r, alpha_comb);

    ADD_BETA2 : ENTITY work.fp_mod_add PORT MAP (beta_r, beta_r, beta2);
    ADD_BETA4 : ENTITY work.fp_mod_add PORT MAP (beta2_r, beta2_r, beta4);
    ADD_BETA8 : ENTITY work.fp_mod_add PORT MAP (beta4_r, beta4_r, beta8);

    SUB_X3   : ENTITY work.fp_mod_sub PORT MAP (alphasq_r, beta8_r, x3_comb);
    SUB_TERM : ENTITY work.fp_mod_sub PORT MAP (beta4_r, x3_r, term_comb);

    ADD_GAMMA2 : ENTITY work.fp_mod_add PORT MAP (gammasq_r, gammasq_r, gamma2);
    ADD_GAMMA4 : ENTITY work.fp_mod_add PORT MAP (gamma2_r, gamma2_r, gamma4);
    ADD_GAMMA8 : ENTITY work.fp_mod_add PORT MAP (gamma4_r, gamma4_r, gamma8);

    SUB_Y3 : ENTITY work.fp_mod_sub PORT MAP (alphaterm_r, gamma8_r, y3_comb);

    SUB_Z3_PARTIAL : ENTITY work.fp_mod_sub PORT MAP (yzsq_r, gamma_r, z3_partial);
    SUB_Z3         : ENTITY work.fp_mod_sub PORT MAP (z3_partial_r, delta_r, z3_comb);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            x1_r <= ZERO; y1_r <= ZERO; z1_r <= ZERO;
            delta_r <= ZERO; gamma_r <= ZERO; yzsq_r <= ZERO;
            beta_r <= ZERO; prod_r <= ZERO; gammasq_r <= ZERO;
            alpha_r <= ZERO; alphasq_r <= ZERO; alphaterm_r <= ZERO;
            beta4_r <= ZERO; gamma4_r <= ZERO;
            prod2_r <= ZERO; beta2_r <= ZERO; gamma2_r <= ZERO;
            beta8_r <= ZERO; gamma8_r <= ZERO; z3_partial_r <= ZERO;
            x3_r <= ZERO; y3_r <= ZERO; z3_r <= ZERO;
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
                        m0a <= z1_in; m0b <= z1_in;
                        m1a <= y1_in; m1b <= y1_in;
                        m2a <= ZERO; m2b <= ZERO;
                        m3a <= ZERO; m3b <= ZERO;
                        m_start <= '1';
                        state <= BATCH0_WAIT;
                    END IF;

                WHEN BATCH0_WAIT =>
                    IF m_done0 = '1' THEN
                        delta_r <= m0p;
                        gamma_r <= m1p;
                        state <= SETTLE0;
                    END IF;

                WHEN SETTLE0 =>
                    m0a <= x1_r; m0b <= gamma_r;
                    m1a <= x1_minus_delta; m1b <= x1_plus_delta;
                    m2a <= gamma_r; m2b <= gamma_r;
                    m3a <= yz_comb; m3b <= yz_comb;
                    m_start <= '1';
                    state <= BATCH1_WAIT;

                WHEN BATCH1_WAIT =>
                    IF m_done0 = '1' THEN
                        beta_r <= m0p;
                        prod_r <= m1p;
                        gammasq_r <= m2p;
                        yzsq_r <= m3p;
                        state <= SETTLE_ALPHA_PRE;
                    END IF;

                WHEN SETTLE_ALPHA_PRE =>
                    prod2_r <= prod2;
                    beta2_r <= beta2;
                    gamma2_r <= gamma2;
                    state <= SETTLE_ALPHA;

                WHEN SETTLE_ALPHA =>
                    alpha_r <= alpha_comb;
                    beta4_r <= beta4;
                    gamma4_r <= gamma4;
                    m0a <= alpha_comb; m0b <= alpha_comb;
                    m1a <= ZERO; m1b <= ZERO;
                    m2a <= ZERO; m2b <= ZERO;
                    m3a <= ZERO; m3b <= ZERO;
                    m_start <= '1';
                    state <= BATCH2_WAIT;

                WHEN BATCH2_WAIT =>
                    beta8_r <= beta8;
                    gamma8_r <= gamma8;
                    z3_partial_r <= z3_partial;
                    IF m_done0 = '1' THEN
                        alphasq_r <= m0p;
                        state <= SETTLE_X3;
                    END IF;

                WHEN SETTLE_X3 =>
                    x3_r <= x3_comb;
                    state <= SETTLE_TERM;

                WHEN SETTLE_TERM =>
                    m0a <= alpha_r; m0b <= term_comb;
                    m1a <= ZERO; m1b <= ZERO;
                    m2a <= ZERO; m2b <= ZERO;
                    m3a <= ZERO; m3b <= ZERO;
                    m_start <= '1';
                    state <= BATCH3_WAIT;

                WHEN BATCH3_WAIT =>
                    IF m_done0 = '1' THEN
                        alphaterm_r <= m0p;
                        state <= SETTLE_Y3;
                    END IF;

                WHEN SETTLE_Y3 =>
                    y3_r <= y3_comb;
                    z3_r <= z3_comb;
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

