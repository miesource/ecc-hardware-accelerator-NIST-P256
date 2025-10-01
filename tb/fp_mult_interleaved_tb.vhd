
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_mult_interleaved_tb IS
END ENTITY fp_mult_interleaved_tb;

ARCHITECTURE sim OF fp_mult_interleaved_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL a_in, b_in, product : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;
BEGIN

    UUT : ENTITY work.fp_mult_interleaved
        PORT MAP (clk, rst_n, start, a_in, b_in, busy, done, product);

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
        PROCEDURE run_case(av, bv, expected : UNSIGNED(W-1 DOWNTO 0);
                            name : STRING) IS
        BEGIN
            WAIT UNTIL RISING_EDGE(clk);
            a_in <= av;
            b_in <= bv;
            start <= '1';
            WAIT UNTIL RISING_EDGE(clk);
            start <= '0';
            WAIT UNTIL done = '1';
            WAIT UNTIL RISING_EDGE(clk);
            IF product = expected THEN
                REPORT "[PASS] " & name;
            ELSE
                REPORT "[FAIL] " & name SEVERITY ERROR;
                errors <= errors + 1;
            END IF;
        END PROCEDURE;
    BEGIN
        rst_n <= '0';
        start <= '0';
        a_in <= (OTHERS => '0');
        b_in <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        run_case(
            x"ffffffff00000001000000000000000000000000ffffffffffffffffffffcfc6",
            x"0000000000000000000000000000000000000000000000000000000000010932",
            x"ffffffff00000001000000000000000000000000ffffffffffffffffce0b93dd",
            "X*Y mod p"
        );

        run_case(x"0000000000000000000000000000000000000000000000000000000000abcdef",
                  TO_UNSIGNED(1, W),
                  x"0000000000000000000000000000000000000000000000000000000000abcdef",
                  "a*1 == a"
        );

        run_case(x"0000000000000000000000000000000000000000000000000000000000abcdef",
                  TO_UNSIGNED(0, W),
                  TO_UNSIGNED(0, W),
                  "a*0 == 0"
        );

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (fp_mult_interleaved)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

