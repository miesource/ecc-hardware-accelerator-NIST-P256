
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_double IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        x1_in, y1_in, z1_in : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        x3_out, y3_out, z3_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY jac_point_double;

ARCHITECTURE rtl OF jac_point_double IS

    TYPE state_t IS (
        IDLE,
        M1_WAIT, M2_WAIT, M3_WAIT,
        SETTLE1, M4_WAIT,
        SETTLE2, M5_WAIT,
        M6_WAIT,
        SETTLE3, SETTLE4, SETTLE5,
        M7_WAIT, M8_WAIT,
        SETTLE6, SETTLE7, OUT_ST, DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL x1_r, y1_r, z1_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL delta_r, gamma_r, beta_r, prod_r, alpha_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL alpha_sq_r, yz_sq_r, gamma_sq_r, alpha_term_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta4_r, gamma4_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_r, y3_r, z3_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL mul_a, mul_b, mul_product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL mul_busy, mul_done : STD_LOGIC;

    SIGNAL x1_plus_delta, prod2, alpha_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL beta2, beta4, beta8 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL yz_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL gamma2, gamma4, gamma8 : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL x1_minus_delta : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL yzsq_minus_gamma, z3_comb : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL x3_comb, term_comb, y3_comb : UNSIGNED(W-1 DOWNTO 0);

BEGIN

    MULT : ENTITY work.fp_mult_interleaved
        PORT MAP (clk, rst_n, m_start, mul_a, mul_b, mul_busy, mul_done, mul_product);

    ADD_X1_PLUS_DELTA : ENTITY work.fp_mod_add PORT MAP (x1_r, delta_r, x1_plus_delta);
    SUB_X1_MINUS_DELTA : ENTITY work.fp_mod_sub PORT MAP (x1_r, delta_r, x1_minus_delta);

    ADD_PROD2  : ENTITY work.fp_mod_add PORT MAP (prod_r, prod_r, prod2);
    ADD_ALPHA  : ENTITY work.fp_mod_add PORT MAP (prod2, prod_r, alpha_comb);

    ADD_BETA2  : ENTITY work.fp_mod_add PORT MAP (beta_r, beta_r, beta2);
    ADD_BETA4  : ENTITY work.fp_mod_add PORT MAP (beta2, beta2, beta4);
    ADD_BETA8  : ENTITY work.fp_mod_add PORT MAP (beta4_r, beta4_r, beta8);

    ADD_YZ     : ENTITY work.fp_mod_add PORT MAP (y1_r, z1_r, yz_comb);

    SUB_YZSQ_GAMMA : ENTITY work.fp_mod_sub PORT MAP (yz_sq_r, gamma_r, yzsq_minus_gamma);
    SUB_Z3         : ENTITY work.fp_mod_sub PORT MAP (yzsq_minus_gamma, delta_r, z3_comb);

    SUB_X3     : ENTITY work.fp_mod_sub PORT MAP (alpha_sq_r, beta8, x3_comb);
    SUB_TERM   : ENTITY work.fp_mod_sub PORT MAP (beta4_r, x3_r, term_comb);

    ADD_GAMMA2 : ENTITY work.fp_mod_add PORT MAP (gamma_sq_r, gamma_sq_r, gamma2);
    ADD_GAMMA4 : ENTITY work.fp_mod_add PORT MAP (gamma2, gamma2, gamma4);
    ADD_GAMMA8 : ENTITY work.fp_mod_add PORT MAP (gamma4_r, gamma4_r, gamma8);

    SUB_Y3     : ENTITY work.fp_mod_sub PORT MAP (alpha_term_r, gamma8, y3_comb);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            x1_r <= (OTHERS => '0'); y1_r <= (OTHERS => '0'); z1_r <= (OTHERS => '0');
            delta_r <= (OTHERS => '0'); gamma_r <= (OTHERS => '0'); beta_r <= (OTHERS => '0');
            prod_r <= (OTHERS => '0'); alpha_r <= (OTHERS => '0');
            alpha_sq_r <= (OTHERS => '0'); yz_sq_r <= (OTHERS => '0');
            gamma_sq_r <= (OTHERS => '0'); alpha_term_r <= (OTHERS => '0');
            beta4_r <= (OTHERS => '0'); gamma4_r <= (OTHERS => '0');
            x3_r <= (OTHERS => '0'); y3_r <= (OTHERS => '0'); z3_r <= (OTHERS => '0');
            m_start <= '0'; mul_a <= (OTHERS => '0'); mul_b <= (OTHERS => '0');
            done <= '0';
            x3_out <= (OTHERS => '0'); y3_out <= (OTHERS => '0'); z3_out <= (OTHERS => '0');
        ELSIF RISING_EDGE(clk) THEN
            m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        x1_r <= x1_in; y1_r <= y1_in; z1_r <= z1_in;
                        mul_a <= z1_in; mul_b <= z1_in; m_start <= '1';
                        state <= M1_WAIT;
                    END IF;

                WHEN M1_WAIT =>
                    IF mul_done = '1' THEN
                        delta_r <= mul_product;
                        mul_a <= y1_r; mul_b <= y1_r; m_start <= '1';
                        state <= M2_WAIT;
                    END IF;

                WHEN M2_WAIT =>
                    IF mul_done = '1' THEN
                        gamma_r <= mul_product;
                        mul_a <= x1_r; mul_b <= mul_product; m_start <= '1';
                        state <= M3_WAIT;
                    END IF;

                WHEN M3_WAIT =>
                    IF mul_done = '1' THEN
                        beta_r <= mul_product;
                        state <= SETTLE1;
                    END IF;

                WHEN SETTLE1 =>
                    mul_a <= x1_minus_delta; mul_b <= x1_plus_delta; m_start <= '1';
                    state <= M4_WAIT;

                WHEN M4_WAIT =>
                    IF mul_done = '1' THEN
                        prod_r <= mul_product;
                        state <= SETTLE2;
                    END IF;

                WHEN SETTLE2 =>
                    alpha_r <= alpha_comb;
                    beta4_r <= beta4;
                    mul_a <= alpha_comb; mul_b <= alpha_comb; m_start <= '1';
                    state <= M5_WAIT;

                WHEN M5_WAIT =>
                    IF mul_done = '1' THEN
                        alpha_sq_r <= mul_product;
                        mul_a <= yz_comb; mul_b <= yz_comb; m_start <= '1';
                        state <= M6_WAIT;
                    END IF;

                WHEN M6_WAIT =>
                    IF mul_done = '1' THEN
                        yz_sq_r <= mul_product;
                        state <= SETTLE3;
                    END IF;

                WHEN SETTLE3 =>
                    x3_r <= x3_comb;
                    state <= SETTLE4;

                WHEN SETTLE4 =>
                    z3_r <= z3_comb;
                    state <= SETTLE5;

                WHEN SETTLE5 =>
                    mul_a <= alpha_r; mul_b <= term_comb; m_start <= '1';
                    state <= M7_WAIT;

                WHEN M7_WAIT =>
                    IF mul_done = '1' THEN
                        alpha_term_r <= mul_product;
                        mul_a <= gamma_r; mul_b <= gamma_r; m_start <= '1';
                        state <= M8_WAIT;
                    END IF;

                WHEN M8_WAIT =>
                    IF mul_done = '1' THEN
                        gamma_sq_r <= mul_product;
                        state <= SETTLE6;
                    END IF;

                WHEN SETTLE6 =>
                    gamma4_r <= gamma4;
                    state <= SETTLE7;

                WHEN SETTLE7 =>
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

