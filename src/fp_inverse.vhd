
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_inverse IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        a_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        inv_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY fp_inverse;

ARCHITECTURE rtl OF fp_inverse IS

    TYPE state_t IS (IDLE, SQ_START, SQ_WAIT, MUL_START, MUL_WAIT, NEXT_BIT, DONE_ST);
    SIGNAL state : state_t;

    SIGNAL a_r, result_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL bit_idx : INTEGER RANGE 0 TO W-1;

    SIGNAL m_start : STD_LOGIC;
    SIGNAL mul_a, mul_b, mul_product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL mul_busy, mul_done : STD_LOGIC;

BEGIN

    MULT : ENTITY work.fp_mult_interleaved
        PORT MAP (
            clk => clk, rst_n => rst_n,
            start => m_start, a_in => mul_a, b_in => mul_b,
            busy => mul_busy, done => mul_done, product => mul_product
        );

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            a_r <= (OTHERS => '0');
            result_r <= (OTHERS => '0');
            bit_idx <= 0;
            m_start <= '0';
            mul_a <= (OTHERS => '0');
            mul_b <= (OTHERS => '0');
            done <= '0';
            inv_out <= (OTHERS => '0');
        ELSIF RISING_EDGE(clk) THEN
            m_start <= '0';
            done <= '0';

            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        a_r <= a_in;
                        result_r <= TO_UNSIGNED(1, W);
                        bit_idx <= W - 1;
                        state <= SQ_START;
                    END IF;

                WHEN SQ_START =>
                    mul_a <= result_r;
                    mul_b <= result_r;
                    m_start <= '1';
                    state <= SQ_WAIT;

                WHEN SQ_WAIT =>
                    IF mul_done = '1' THEN
                        result_r <= mul_product;
                        IF P_MINUS_2(bit_idx) = '1' THEN
                            state <= MUL_START;
                        ELSE
                            state <= NEXT_BIT;
                        END IF;
                    END IF;

                WHEN MUL_START =>
                    mul_a <= result_r;
                    mul_b <= a_r;
                    m_start <= '1';
                    state <= MUL_WAIT;

                WHEN MUL_WAIT =>
                    IF mul_done = '1' THEN
                        result_r <= mul_product;
                        state <= NEXT_BIT;
                    END IF;

                WHEN NEXT_BIT =>
                    IF bit_idx = 0 THEN
                        state <= DONE_ST;
                    ELSE
                        bit_idx <= bit_idx - 1;
                        state <= SQ_START;
                    END IF;

                WHEN DONE_ST =>
                    inv_out <= result_r;
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

