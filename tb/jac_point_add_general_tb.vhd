
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY jac_point_add_general_tb IS
END ENTITY jac_point_add_general_tb;

ARCHITECTURE sim OF jac_point_add_general_tb IS
    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;
    SIGNAL start : STD_LOGIC := '0';
    SIGNAL x1, y1, z1, x2, y2, z2, x3, y3, z3 : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy, done : STD_LOGIC;
    SIGNAL errors : INTEGER := 0;

    CONSTANT J2G_X : UNSIGNED(W-1 DOWNTO 0) := x"9a978f59acd1b5ad570e7d52dcfcde43804b42274f61ddcf1e7d848391d6c70f";
    CONSTANT J2G_Y : UNSIGNED(W-1 DOWNTO 0) := x"4126885e7f786af905338238e5346d5fe77fc46388668bd0fd59be3190d2f5d1";
    CONSTANT J2G_Z : UNSIGNED(W-1 DOWNTO 0) := x"9fc685c5fc34ff371dcfd694f81f3c2c579c66aed662bd9d976c80d06f7ea3ea";

    CONSTANT J3G_X : UNSIGNED(W-1 DOWNTO 0) := x"0ec88440c8b00a9e572bf1bceb7d0c5906bd65990a9b7081130bd72e2c136ca0";
    CONSTANT J3G_Y : UNSIGNED(W-1 DOWNTO 0) := x"c0bc77e1339e899101f8e8eccf79c3f7f4bbdd1bf96f6446199bd423026a60d6";
    CONSTANT J3G_Z : UNSIGNED(W-1 DOWNTO 0) := x"dd27cb52a31d1f6e041accf1103de05ba0a5edd74b738d51fe3397de0e3fc306";

    CONSTANT EXP_X3 : UNSIGNED(W-1 DOWNTO 0) := x"5af04b0fc0dc15fb96536041be03fed47925989e16236ab7ad9a804592f5072e";
    CONSTANT EXP_Y3 : UNSIGNED(W-1 DOWNTO 0) := x"5458b72ac086053bc43a11bccec73e94c0e46c599811db9b533681358efdebcd";
    CONSTANT EXP_Z3 : UNSIGNED(W-1 DOWNTO 0) := x"0de109189f3964a3b5f65a70d139bb7ee92641545cabce02566a0f9291aeafeb";
BEGIN

    UUT : ENTITY work.jac_point_add_general
        PORT MAP (clk, rst_n, start, x1, y1, z1, x2, y2, z2, busy, done, x3, y3, z3);

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
    BEGIN
        rst_n <= '0';
        x1 <= (OTHERS => '0'); y1 <= (OTHERS => '0'); z1 <= (OTHERS => '0');
        x2 <= (OTHERS => '0'); y2 <= (OTHERS => '0'); z2 <= (OTHERS => '0');
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        WAIT UNTIL RISING_EDGE(clk);
        x1 <= J2G_X; y1 <= J2G_Y; z1 <= J2G_Z;
        x2 <= J3G_X; y2 <= J3G_Y; z2 <= J3G_Z;
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF x3 = EXP_X3 THEN REPORT "[PASS] (2G+3G).X"; ELSE
            REPORT "[FAIL] (2G+3G).X" SEVERITY ERROR; errors <= errors + 1; END IF;
        IF y3 = EXP_Y3 THEN REPORT "[PASS] (2G+3G).Y"; ELSE
            REPORT "[FAIL] (2G+3G).Y" SEVERITY ERROR; errors <= errors + 1; END IF;
        IF z3 = EXP_Z3 THEN REPORT "[PASS] (2G+3G).Z"; ELSE
            REPORT "[FAIL] (2G+3G).Z" SEVERITY ERROR; errors <= errors + 1; END IF;

        WAIT UNTIL RISING_EDGE(clk);
        x1 <= (OTHERS => '0'); y1 <= (OTHERS => '0'); z1 <= (OTHERS => '0');
        x2 <= J3G_X; y2 <= J3G_Y; z2 <= J3G_Z;
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF x3 = J3G_X AND y3 = J3G_Y AND z3 = J3G_Z THEN
            REPORT "[PASS] O + 3G == 3G (Z1=0 override)";
        ELSE
            REPORT "[FAIL] O + 3G == 3G (Z1=0 override)" SEVERITY ERROR; errors <= errors + 1;
        END IF;

        WAIT UNTIL RISING_EDGE(clk);
        x1 <= J2G_X; y1 <= J2G_Y; z1 <= J2G_Z;
        x2 <= (OTHERS => '0'); y2 <= (OTHERS => '0'); z2 <= (OTHERS => '0');
        start <= '1';
        WAIT UNTIL RISING_EDGE(clk);
        start <= '0';
        WAIT UNTIL done = '1';
        WAIT UNTIL RISING_EDGE(clk);

        IF x3 = J2G_X AND y3 = J2G_Y AND z3 = J2G_Z THEN
            REPORT "[PASS] 2G + O == 2G (Z2=0 override)";
        ELSE
            REPORT "[FAIL] 2G + O == 2G (Z2=0 override)" SEVERITY ERROR; errors <= errors + 1;
        END IF;

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (jac_point_add_general)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

