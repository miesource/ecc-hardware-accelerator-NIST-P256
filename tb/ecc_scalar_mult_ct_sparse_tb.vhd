
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY ecc_scalar_mult_ct_sparse_tb IS
END ENTITY ecc_scalar_mult_ct_sparse_tb;

ARCHITECTURE sim OF ecc_scalar_mult_ct_sparse_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL k_in, px_in, py_in, qx_out, qy_out : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done, result_is_infinity : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;
    SIGNAL cycle_count : INTEGER := 0;
BEGIN

    UUT : ENTITY work.ecc_scalar_mult_ct
        PORT MAP (clk, rst_n, start, k_in, px_in, py_in,
                    busy, done, result_is_infinity, qx_out, qy_out);

    clk <= NOT clk AFTER 5 ns;

    PROCESS (clk)
    BEGIN
        IF RISING_EDGE(clk) THEN
            IF start = '1' THEN
                cycle_count <= 0;
            ELSIF busy = '1' THEN
                cycle_count <= cycle_count + 1;
            END IF;
        END IF;
    END PROCESS;

    STIM : PROCESS
    BEGIN
        rst_n <= '0';
        k_in <= (OTHERS => '0'); px_in <= (OTHERS => '0'); py_in <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        WAIT UNTIL RISING_EDGE(clk);
        k_in <= TO_UNSIGNED(1, W); px_in <= GX; py_in <= GY;
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF result_is_infinity = '1' THEN
            REPORT "[FAIL] 1*G: got infinity" SEVERITY ERROR;
            errors <= errors + 1;
        ELSIF qx_out = GX AND qy_out = GY THEN
            REPORT "[PASS] 1*G == G";
        ELSE
            REPORT "[FAIL] 1*G == G" SEVERITY ERROR;
            errors <= errors + 1;
        END IF;

        REPORT "SPARSE_CYCLE_COUNT=" & INTEGER'IMAGE(cycle_count);

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (sparse)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

