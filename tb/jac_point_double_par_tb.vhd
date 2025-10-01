
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_double_par_tb IS
END ENTITY jac_point_double_par_tb;

ARCHITECTURE sim OF jac_point_double_par_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL x1, y1, z1, x3, y3, z3 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;

    CONSTANT EXP_X3 : UNSIGNED(W-1 DOWNTO 0) :=
        x"9a978f59acd1b5ad570e7d52dcfcde43804b42274f61ddcf1e7d848391d6c70f";
    CONSTANT EXP_Y3 : UNSIGNED(W-1 DOWNTO 0) :=
        x"4126885e7f786af905338238e5346d5fe77fc46388668bd0fd59be3190d2f5d1";
    CONSTANT EXP_Z3 : UNSIGNED(W-1 DOWNTO 0) :=
        x"9fc685c5fc34ff371dcfd694f81f3c2c579c66aed662bd9d976c80d06f7ea3ea";
BEGIN

    UUT : ENTITY work.jac_point_double_par
        PORT MAP (clk, rst_n, start, x1, y1, z1, busy, done, x3, y3, z3);

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
    BEGIN
        rst_n <= '0';
        x1 <= (OTHERS => '0'); y1 <= (OTHERS => '0'); z1 <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        WAIT UNTIL RISING_EDGE(clk);
        x1 <= GX; y1 <= GY; z1 <= TO_UNSIGNED(1, W);
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF x3 = EXP_X3 THEN
            REPORT "[PASS] 2G.X";
        ELSE
            REPORT "[FAIL] 2G.X" SEVERITY ERROR; errors <= errors + 1;
        END IF;

        IF y3 = EXP_Y3 THEN
            REPORT "[PASS] 2G.Y";
        ELSE
            REPORT "[FAIL] 2G.Y" SEVERITY ERROR; errors <= errors + 1;
        END IF;

        IF z3 = EXP_Z3 THEN
            REPORT "[PASS] 2G.Z";
        ELSE
            REPORT "[FAIL] 2G.Z" SEVERITY ERROR; errors <= errors + 1;
        END IF;

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (jac_point_double_par)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

