
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY ecc_scalar_mult IS
    PORT (
        clk    : IN  STD_LOGIC;
        rst_n  : IN  STD_LOGIC;
        start  : IN  STD_LOGIC;
        k_in   : IN  UNSIGNED(W-1 DOWNTO 0);
        k_len  : IN  INTEGER RANGE 0 TO W;
        px_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        py_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        busy   : OUT STD_LOGIC;
        done   : OUT STD_LOGIC;
        result_is_infinity : OUT STD_LOGIC;
        qx_out : OUT UNSIGNED(W-1 DOWNTO 0);
        qy_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY ecc_scalar_mult;

ARCHITECTURE rtl OF ecc_scalar_mult IS

    TYPE state_t IS (
        IDLE,
        DBL_START, DBL_WAIT,
        ADD_START, ADD_WAIT,
        NEXT_BIT,
        CONV_INV_START, CONV_INV_WAIT,
        CONV_MUL1_START, CONV_MUL1_WAIT,
        CONV_MUL2_START, CONV_MUL2_WAIT,
        CONV_MUL3_START, CONV_MUL3_WAIT,
        CONV_MUL4_START, CONV_MUL4_WAIT,
        DONE_ST
    );
    SIGNAL state : state_t;

    SIGNAL px_r, py_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL k_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL bit_idx : INTEGER RANGE 0 TO W-1;

    SIGNAL xacc, yacc, zacc : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL zinv_r, zinv2_r, zinv3_r : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL pd_start, pd_busy, pd_done : STD_LOGIC;
    SIGNAL pd_x3, pd_y3, pd_z3 : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL pa_start, pa_busy, pa_done : STD_LOGIC;
    SIGNAL pa_x3, pa_y3, pa_z3 : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL inv_start, inv_busy, inv_done : STD_LOGIC;
    SIGNAL inv_out : UNSIGNED(W-1 DOWNTO 0);

    SIGNAL m_start : STD_LOGIC;
    SIGNAL mul_a, mul_b, mul_product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL mul_busy, mul_done : STD_LOGIC;

BEGIN

    PD : ENTITY work.jac_point_double
        PORT MAP (clk, rst_n, pd_start, xacc, yacc, zacc, pd_busy, pd_done, pd_x3, pd_y3, pd_z3);

    PA : ENTITY work.jac_point_add
        PORT MAP (clk, rst_n, pa_start, px_r, py_r, xacc, yacc, zacc, pa_busy, pa_done, pa_x3, pa_y3, pa_z3);

    INV : ENTITY work.fp_inverse
        PORT MAP (clk, rst_n, inv_start, zacc, inv_busy, inv_done, inv_out);

    MULT : ENTITY work.fp_mult_interleaved
        PORT MAP (clk, rst_n, m_start, mul_a, mul_b, mul_busy, mul_done, mul_product);

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            px_r <= (OTHERS => '0'); py_r <= (OTHERS => '0');
            k_r <= (OTHERS => '0'); bit_idx <= 0;
            xacc <= (OTHERS => '0'); yacc <= (OTHERS => '0'); zacc <= (OTHERS => '0');
            zinv_r <= (OTHERS => '0'); zinv2_r <= (OTHERS => '0'); zinv3_r <= (OTHERS => '0');
            pd_start <= '0'; pa_start <= '0'; inv_start <= '0'; m_start <= '0';
            mul_a <= (OTHERS => '0'); mul_b <= (OTHERS => '0');
            done <= '0'; result_is_infinity <= '0';
            qx_out <= (OTHERS => '0'); qy_out <= (OTHERS => '0');
        ELSIF RISING_EDGE(clk) THEN
            pd_start <= '0'; pa_start <= '0'; inv_start <= '0'; m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        px_r <= px_in; py_r <= py_in; k_r <= k_in;
                        IF k_len = 0 THEN
                            result_is_infinity <= '1';
                            qx_out <= (OTHERS => '0'); qy_out <= (OTHERS => '0');
                            state <= DONE_ST;
                        ELSE
                            bit_idx <= k_len - 1;
                            xacc <= (OTHERS => '0'); yacc <= (OTHERS => '0'); zacc <= (OTHERS => '0');
                            result_is_infinity <= '0';
                            state <= DBL_START;
                        END IF;
                    END IF;

                WHEN DBL_START =>
                    pd_start <= '1';
                    state <= DBL_WAIT;

                WHEN DBL_WAIT =>
                    IF pd_done = '1' THEN
                        xacc <= pd_x3; yacc <= pd_y3; zacc <= pd_z3;
                        IF k_r(bit_idx) = '1' THEN
                            IF pd_z3 = TO_UNSIGNED(0, W) THEN
                                xacc <= px_r; yacc <= py_r; zacc <= TO_UNSIGNED(1, W);
                                state <= NEXT_BIT;
                            ELSE
                                state <= ADD_START;
                            END IF;
                        ELSE
                            state <= NEXT_BIT;
                        END IF;
                    END IF;

                WHEN ADD_START =>
                    pa_start <= '1';
                    state <= ADD_WAIT;

                WHEN ADD_WAIT =>
                    IF pa_done = '1' THEN
                        xacc <= pa_x3; yacc <= pa_y3; zacc <= pa_z3;
                        state <= NEXT_BIT;
                    END IF;

                WHEN NEXT_BIT =>
                    IF bit_idx = 0 THEN
                        state <= CONV_INV_START;
                    ELSE
                        bit_idx <= bit_idx - 1;
                        state <= DBL_START;
                    END IF;

                WHEN CONV_INV_START =>
                    IF zacc = TO_UNSIGNED(0, W) THEN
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
                        mul_a <= xacc; mul_b <= zinv2_r; m_start <= '1';
                        state <= CONV_MUL3_WAIT;
                    END IF;

                WHEN CONV_MUL3_WAIT =>
                    IF mul_done = '1' THEN
                        qx_out <= mul_product;
                        mul_a <= yacc; mul_b <= zinv3_r; m_start <= '1';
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

                WHEN OTHERS =>
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

