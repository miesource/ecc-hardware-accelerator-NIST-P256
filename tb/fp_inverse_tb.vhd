
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_inverse_tb IS
END ENTITY fp_inverse_tb;

ARCHITECTURE sim OF fp_inverse_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL a_in, inv_out : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;
BEGIN

    UUT : ENTITY work.fp_inverse
        PORT MAP (clk, rst_n, start, a_in, busy, done, inv_out);

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
        VARIABLE y, expected : UNSIGNED(W-1 DOWNTO 0);
    BEGIN
        rst_n <= '0';
        a_in <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        y := x"0000000000000000000000000000000000000000000000000000000000010932";
        expected := x"f11057b8689552ec77579c63f101dcdf0541aa31fa2aa3e8cd501599638aaec4";

        WAIT UNTIL RISING_EDGE(clk);
        a_in <= y;
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF inv_out = expected THEN
            REPORT "[PASS] Y^-1";
        ELSE
            REPORT "[FAIL] Y^-1" SEVERITY ERROR;
            errors <= errors + 1;
        END IF;

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (fp_inverse)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

