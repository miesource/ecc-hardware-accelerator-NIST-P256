
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY ecc_scalar_mult_tb IS
END ENTITY ecc_scalar_mult_tb;

ARCHITECTURE sim OF ecc_scalar_mult_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL k_in : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL k_len : INTEGER RANGE 0 TO W;
    SIGNAL px_in, py_in, qx_out, qy_out : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done, result_is_infinity : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;
BEGIN

    UUT : ENTITY work.ecc_scalar_mult
        PORT MAP (clk, rst_n, start, k_in, k_len, px_in, py_in,
                    busy, done, result_is_infinity, qx_out, qy_out);

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
        PROCEDURE run_case(kv : UNSIGNED(W-1 DOWNTO 0); klen : INTEGER;
                            exp_x, exp_y : UNSIGNED(W-1 DOWNTO 0); name : STRING) IS
        BEGIN
            WAIT UNTIL RISING_EDGE(clk);
            k_in <= kv; k_len <= klen; px_in <= GX; py_in <= GY;
            start <= '1';
            WAIT UNTIL RISING_EDGE(clk);
            start <= '0';
            WAIT UNTIL done = '1';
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
        k_in <= (OTHERS => '0'); k_len <= 0; px_in <= (OTHERS => '0'); py_in <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        run_case(TO_UNSIGNED(2, W), 2,
            x"7cf27b188d034f7e8a52380304b51ac3c08969e277f21b35a60b48fc47669978",
            x"07775510db8ed040293d9ac69f7430dbba7dade63ce982299e04b79d227873d1",
            "2*G");

        run_case(TO_UNSIGNED(5, W), 3,
            x"51590b7a515140d2d784c85608668fdfef8c82fd1f5be52421554a0dc3d033ed",
            x"e0c17da8904a727d8ae1bf36bf8a79260d012f00d4d80888d1d0bb44fda16da4",
            "5*G");

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (ecc_scalar_mult)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

