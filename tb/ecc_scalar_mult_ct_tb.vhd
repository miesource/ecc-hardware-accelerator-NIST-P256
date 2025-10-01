
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE STD.TEXTIO.ALL;
USE work.fp_pkg.ALL;

ENTITY ecc_scalar_mult_ct_tb IS
END ENTITY ecc_scalar_mult_ct_tb;

ARCHITECTURE sim OF ecc_scalar_mult_ct_tb IS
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
        VARIABLE cycles_k1, cycles_k5 : INTEGER;

        PROCEDURE run_case(kv : UNSIGNED(W-1 DOWNTO 0);
                            exp_x, exp_y : UNSIGNED(W-1 DOWNTO 0);
                            name : STRING; cycles_out : OUT INTEGER) IS
        BEGIN
            WAIT UNTIL RISING_EDGE(clk);
            k_in <= kv; px_in <= GX; py_in <= GY;
            start <= '1';
            WAIT UNTIL RISING_EDGE(clk);
            start <= '0';
            WAIT UNTIL done = '1';
            cycles_out := cycle_count;
            WAIT UNTIL RISING_EDGE(clk);
            IF result_is_infinity = '1' THEN
                REPORT "[FAIL] " & name & ": got infinity" SEVERITY ERROR;
                errors <= errors + 1;
            ELSIF qx_out = exp_x AND qy_out = exp_y THEN
                REPORT "[PASS] " & name;
            ELSE
                REPORT "[FAIL] " & name SEVERITY ERROR;
                errors <= errors + 1;
            END IF;
        END PROCEDURE;
    BEGIN
        rst_n <= '0';
        k_in <= (OTHERS => '0'); px_in <= (OTHERS => '0'); py_in <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        run_case(TO_UNSIGNED(1, W),
            GX, GY,
            "1*G (sparse scalar)", cycles_k1);

        run_case(TO_UNSIGNED(5, W),
            x"51590b7a515140d2d784c85608668fdfef8c82fd1f5be52421554a0dc3d033ed",
            x"e0c17da8904a727d8ae1bf36bf8a79260d012f00d4d80888d1d0bb44fda16da4",
            "5*G", cycles_k5);

        REPORT "cycle count for k=1: " & INTEGER'IMAGE(cycles_k1);
        REPORT "cycle count for k=5: " & INTEGER'IMAGE(cycles_k5);

        IF cycles_k1 = cycles_k5 THEN
            REPORT "[PASS] identical cycle count for very different bit patterns (k=1 vs k=5)";
        ELSE
            REPORT "[FAIL] cycle count differs: k=1 took " & INTEGER'IMAGE(cycles_k1) &
                    ", k=5 took " & INTEGER'IMAGE(cycles_k5) SEVERITY ERROR;
            errors <= errors + 1;
        END IF;

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (ecc_scalar_mult_ct)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

