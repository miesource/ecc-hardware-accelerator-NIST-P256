
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY axi_lite_ecc_wrapper_tb IS
END ENTITY axi_lite_ecc_wrapper_tb;

ARCHITECTURE sim OF axi_lite_ecc_wrapper_tb IS
    CONSTANT ADDR_W : INTEGER := 8;
    CONSTANT DATA_W : INTEGER := 32;

    SIGNAL clk : STD_LOGIC := '0';
    SIGNAL rst_n : STD_LOGIC;

    SIGNAL awaddr  : STD_LOGIC_VECTOR(ADDR_W-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL awvalid : STD_LOGIC := '0';
    SIGNAL awready : STD_LOGIC;
    SIGNAL wdata   : STD_LOGIC_VECTOR(DATA_W-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL wstrb   : STD_LOGIC_VECTOR(3 DOWNTO 0) := (OTHERS => '1');
    SIGNAL wvalid  : STD_LOGIC := '0';
    SIGNAL wready  : STD_LOGIC;
    SIGNAL bresp   : STD_LOGIC_VECTOR(1 DOWNTO 0);
    SIGNAL bvalid  : STD_LOGIC;
    SIGNAL bready  : STD_LOGIC := '0';

    SIGNAL araddr  : STD_LOGIC_VECTOR(ADDR_W-1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL arvalid : STD_LOGIC := '0';
    SIGNAL arready : STD_LOGIC;
    SIGNAL rdata   : STD_LOGIC_VECTOR(DATA_W-1 DOWNTO 0);
    SIGNAL rresp   : STD_LOGIC_VECTOR(1 DOWNTO 0);
    SIGNAL rvalid  : STD_LOGIC;
    SIGNAL rready  : STD_LOGIC := '0';

    SIGNAL errors : INTEGER := 0;

    FUNCTION word_slice_const(v : UNSIGNED(W-1 DOWNTO 0); idx : INTEGER)
        RETURN STD_LOGIC_VECTOR IS
        VARIABLE hi : INTEGER;
    BEGIN
        hi := W - 1 - 32*idx;
        RETURN STD_LOGIC_VECTOR(v(hi DOWNTO hi-31));
    END FUNCTION;
BEGIN

    UUT : ENTITY work.axi_lite_ecc_wrapper
        GENERIC MAP (C_S_AXI_ADDR_WIDTH => ADDR_W, C_S_AXI_DATA_WIDTH => DATA_W)
        PORT MAP (
            s_axi_aclk => clk, s_axi_aresetn => rst_n,
            s_axi_awaddr => awaddr, s_axi_awvalid => awvalid, s_axi_awready => awready,
            s_axi_wdata => wdata, s_axi_wstrb => wstrb, s_axi_wvalid => wvalid, s_axi_wready => wready,
            s_axi_bresp => bresp, s_axi_bvalid => bvalid, s_axi_bready => bready,
            s_axi_araddr => araddr, s_axi_arvalid => arvalid, s_axi_arready => arready,
            s_axi_rdata => rdata, s_axi_rresp => rresp, s_axi_rvalid => rvalid, s_axi_rready => rready
        );

    clk <= NOT clk AFTER 5 ns;

    STIM : PROCESS
        PROCEDURE axi_write(addr : INTEGER; data : STD_LOGIC_VECTOR(31 DOWNTO 0)) IS
        BEGIN
            WAIT UNTIL RISING_EDGE(clk);
            awaddr <= STD_LOGIC_VECTOR(TO_UNSIGNED(addr, ADDR_W));
            wdata  <= data;
            awvalid <= '1';
            wvalid  <= '1';
            WAIT UNTIL RISING_EDGE(clk) AND awready = '1' AND wready = '1';
            awvalid <= '0';
            wvalid  <= '0';
            bready <= '1';
            WAIT UNTIL RISING_EDGE(clk) AND bvalid = '1';
            bready <= '0';
        END PROCEDURE;

        PROCEDURE axi_read(addr : INTEGER; result : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)) IS
        BEGIN
            WAIT UNTIL RISING_EDGE(clk);
            araddr <= STD_LOGIC_VECTOR(TO_UNSIGNED(addr, ADDR_W));
            arvalid <= '1';
            WAIT UNTIL RISING_EDGE(clk) AND arready = '1';
            arvalid <= '0';
            rready <= '1';
            WAIT UNTIL RISING_EDGE(clk) AND rvalid = '1';
            result := rdata;
            rready <= '0';
        END PROCEDURE;

        VARIABLE rd : STD_LOGIC_VECTOR(31 DOWNTO 0);
        VARIABLE qx, qy : UNSIGNED(W-1 DOWNTO 0);

        CONSTANT EXP_X : UNSIGNED(W-1 DOWNTO 0) :=
            x"51590b7a515140d2d784c85608668fdfef8c82fd1f5be52421554a0dc3d033ed";
        CONSTANT EXP_Y : UNSIGNED(W-1 DOWNTO 0) :=
            x"e0c17da8904a727d8ae1bf36bf8a79260d012f00d4d80888d1d0bb44fda16da4";
    BEGIN
        rst_n <= '0';
        WAIT FOR 20 ns;
        rst_n <= '1';
        WAIT FOR 20 ns;

        axi_write(16#10#, x"00000000");
        axi_write(16#14#, x"00000000");
        axi_write(16#18#, x"00000000");
        axi_write(16#1C#, x"00000000");
        axi_write(16#20#, x"00000000");
        axi_write(16#24#, x"00000000");
        axi_write(16#28#, x"00000000");
        axi_write(16#2C#, x"00000005");

        axi_write(16#30#, word_slice_const(GX, 0)); axi_write(16#34#, word_slice_const(GX, 1));
        axi_write(16#38#, word_slice_const(GX, 2)); axi_write(16#3C#, word_slice_const(GX, 3));
        axi_write(16#40#, word_slice_const(GX, 4)); axi_write(16#44#, word_slice_const(GX, 5));
        axi_write(16#48#, word_slice_const(GX, 6)); axi_write(16#4C#, word_slice_const(GX, 7));

        axi_write(16#50#, word_slice_const(GY, 0)); axi_write(16#54#, word_slice_const(GY, 1));
        axi_write(16#58#, word_slice_const(GY, 2)); axi_write(16#5C#, word_slice_const(GY, 3));
        axi_write(16#60#, word_slice_const(GY, 4)); axi_write(16#64#, word_slice_const(GY, 5));
        axi_write(16#68#, word_slice_const(GY, 6)); axi_write(16#6C#, word_slice_const(GY, 7));

        axi_write(16#00#, x"00000001");

        LOOP
            axi_read(16#04#, rd);
            EXIT WHEN rd(1) = '1';
        END LOOP;

        IF rd(2) = '1' THEN
            REPORT "[FAIL] result_is_infinity set unexpectedly" SEVERITY ERROR;
            errors <= errors + 1;
        END IF;

        axi_read(16#70#, rd); qx(255 DOWNTO 224) := UNSIGNED(rd);
        axi_read(16#74#, rd); qx(223 DOWNTO 192) := UNSIGNED(rd);
        axi_read(16#78#, rd); qx(191 DOWNTO 160) := UNSIGNED(rd);
        axi_read(16#7C#, rd); qx(159 DOWNTO 128) := UNSIGNED(rd);
        axi_read(16#80#, rd); qx(127 DOWNTO 96)  := UNSIGNED(rd);
        axi_read(16#84#, rd); qx(95 DOWNTO 64)   := UNSIGNED(rd);
        axi_read(16#88#, rd); qx(63 DOWNTO 32)   := UNSIGNED(rd);
        axi_read(16#8C#, rd); qx(31 DOWNTO 0)    := UNSIGNED(rd);

        axi_read(16#90#, rd); qy(255 DOWNTO 224) := UNSIGNED(rd);
        axi_read(16#94#, rd); qy(223 DOWNTO 192) := UNSIGNED(rd);
        axi_read(16#98#, rd); qy(191 DOWNTO 160) := UNSIGNED(rd);
        axi_read(16#9C#, rd); qy(159 DOWNTO 128) := UNSIGNED(rd);
        axi_read(16#A0#, rd); qy(127 DOWNTO 96)  := UNSIGNED(rd);
        axi_read(16#A4#, rd); qy(95 DOWNTO 64)   := UNSIGNED(rd);
        axi_read(16#A8#, rd); qy(63 DOWNTO 32)   := UNSIGNED(rd);
        axi_read(16#AC#, rd); qy(31 DOWNTO 0)    := UNSIGNED(rd);

        IF qx = EXP_X AND qy = EXP_Y THEN
            REPORT "[PASS] 5*G via AXI4-Lite register map";
        ELSE
            REPORT "[FAIL] 5*G via AXI4-Lite register map" SEVERITY ERROR;
            errors <= errors + 1;
        END IF;

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (axi_lite_ecc_wrapper)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

