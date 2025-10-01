
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_mult_interleaved IS
    PORT (
        clk   : IN  STD_LOGIC;
        rst_n : IN  STD_LOGIC;
        start : IN  STD_LOGIC;
        a_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        b_in  : IN  UNSIGNED(W-1 DOWNTO 0);
        busy  : OUT STD_LOGIC;
        done  : OUT STD_LOGIC;
        product : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY fp_mult_interleaved;

ARCHITECTURE rtl OF fp_mult_interleaved IS

    TYPE state_t IS (IDLE, RUN, DONE_ST);
    SIGNAL state : state_t;

    SIGNAL a_r, b_r, c_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL cnt : INTEGER RANGE 0 TO W-1;

    SIGNAL c_doubled  : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL c_plus_b   : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL c_next     : UNSIGNED(W-1 DOWNTO 0);

BEGIN

    DOUBLER : ENTITY work.fp_mod_add
        PORT MAP (a_in => c_r, b_in => c_r, m_out => c_doubled);

    ADDER : ENTITY work.fp_mod_add
        PORT MAP (a_in => c_doubled, b_in => b_r, m_out => c_plus_b);

    c_next <= c_plus_b WHEN a_r(cnt) = '1' ELSE c_doubled;

    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            state <= IDLE;
            a_r <= (OTHERS => '0');
            b_r <= (OTHERS => '0');
            c_r <= (OTHERS => '0');
            cnt <= 0;
            done <= '0';
            product <= (OTHERS => '0');
        ELSIF RISING_EDGE(clk) THEN
            done <= '0';
            CASE state IS
                WHEN IDLE =>
                    IF start = '1' THEN
                        a_r <= a_in;
                        b_r <= b_in;
                        c_r <= (OTHERS => '0');
                        cnt <= W - 1;
                        state <= RUN;
                    END IF;

                WHEN RUN =>
                    c_r <= c_next;
                    IF cnt = 0 THEN
                        state <= DONE_ST;
                    ELSE
                        cnt <= cnt - 1;
                    END IF;

                WHEN DONE_ST =>
                    product <= c_r;
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

    busy <= '0' WHEN state = IDLE ELSE '1';

END ARCHITECTURE rtl;

