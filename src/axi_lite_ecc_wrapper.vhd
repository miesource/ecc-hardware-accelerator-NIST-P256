
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY axi_lite_ecc_wrapper IS
    GENERIC (
        C_S_AXI_ADDR_WIDTH : INTEGER := 8;
        C_S_AXI_DATA_WIDTH : INTEGER := 32
    );
    PORT (
        s_axi_aclk    : IN  STD_LOGIC;
        s_axi_aresetn : IN  STD_LOGIC;

        s_axi_awaddr  : IN  STD_LOGIC_VECTOR(C_S_AXI_ADDR_WIDTH-1 DOWNTO 0);
        s_axi_awvalid : IN  STD_LOGIC;
        s_axi_awready : OUT STD_LOGIC;

        s_axi_wdata   : IN  STD_LOGIC_VECTOR(C_S_AXI_DATA_WIDTH-1 DOWNTO 0);
        s_axi_wstrb   : IN  STD_LOGIC_VECTOR((C_S_AXI_DATA_WIDTH/8)-1 DOWNTO 0);
        s_axi_wvalid  : IN  STD_LOGIC;
        s_axi_wready  : OUT STD_LOGIC;

        s_axi_bresp   : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_bvalid  : OUT STD_LOGIC;
        s_axi_bready  : IN  STD_LOGIC;

        s_axi_araddr  : IN  STD_LOGIC_VECTOR(C_S_AXI_ADDR_WIDTH-1 DOWNTO 0);
        s_axi_arvalid : IN  STD_LOGIC;
        s_axi_arready : OUT STD_LOGIC;

        s_axi_rdata   : OUT STD_LOGIC_VECTOR(C_S_AXI_DATA_WIDTH-1 DOWNTO 0);
        s_axi_rresp   : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_rvalid  : OUT STD_LOGIC;
        s_axi_rready  : IN  STD_LOGIC
    );
END ENTITY axi_lite_ecc_wrapper;

ARCHITECTURE rtl OF axi_lite_ecc_wrapper IS

    CONSTANT AXI_OKAY : STD_LOGIC_VECTOR(1 DOWNTO 0) := "00";

    TYPE axi_state_t IS (IDLE, WRITE_ACT, WRITE_RESP, READ_ACT, READ_RESP);
    SIGNAL axi_state : axi_state_t;

    SIGNAL awaddr_r : UNSIGNED(C_S_AXI_ADDR_WIDTH-1 DOWNTO 0);
    SIGNAL araddr_r : UNSIGNED(C_S_AXI_ADDR_WIDTH-1 DOWNTO 0);
    SIGNAL wdata_r  : STD_LOGIC_VECTOR(C_S_AXI_DATA_WIDTH-1 DOWNTO 0);

    SIGNAL awready_i, wready_i, bvalid_i, arready_i, rvalid_i : STD_LOGIC;
    SIGNAL rdata_i : STD_LOGIC_VECTOR(C_S_AXI_DATA_WIDTH-1 DOWNTO 0);

    SIGNAL k_in_r, px_in_r, py_in_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL qx_out_r, qy_out_r : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL busy_i, done_level_r, result_is_infinity_r : STD_LOGIC;

    SIGNAL core_start, core_busy, core_done, core_result_is_infinity : STD_LOGIC;
    SIGNAL core_qx, core_qy : UNSIGNED(W-1 DOWNTO 0);

    FUNCTION word_slice(v : UNSIGNED(W-1 DOWNTO 0); idx : INTEGER)
        RETURN STD_LOGIC_VECTOR IS
        VARIABLE hi : INTEGER;
    BEGIN
        hi := W - 1 - 32*idx;
        RETURN STD_LOGIC_VECTOR(v(hi DOWNTO hi-31));
    END FUNCTION;

BEGIN

    CORE : ENTITY work.ecc_scalar_mult_ct
        PORT MAP (
            clk => s_axi_aclk, rst_n => s_axi_aresetn,
            start => core_start, k_in => k_in_r, px_in => px_in_r, py_in => py_in_r,
            busy => core_busy, done => core_done,
            result_is_infinity => core_result_is_infinity,
            qx_out => core_qx, qy_out => core_qy
        );

    s_axi_awready <= awready_i;
    s_axi_wready  <= wready_i;
    s_axi_bresp   <= AXI_OKAY;
    s_axi_bvalid  <= bvalid_i;
    s_axi_arready <= arready_i;
    s_axi_rdata   <= rdata_i;
    s_axi_rresp   <= AXI_OKAY;
    s_axi_rvalid  <= rvalid_i;

    PROCESS (s_axi_aclk, s_axi_aresetn)
        VARIABLE waddr_int : INTEGER;
        VARIABLE raddr_int : INTEGER;
    BEGIN
        IF s_axi_aresetn = '0' THEN
            axi_state <= IDLE;
            awready_i <= '0'; wready_i <= '0'; bvalid_i <= '0';
            arready_i <= '0'; rvalid_i <= '0';
            rdata_i <= (OTHERS => '0');
            awaddr_r <= (OTHERS => '0'); araddr_r <= (OTHERS => '0');
            wdata_r <= (OTHERS => '0');
            k_in_r <= (OTHERS => '0'); px_in_r <= (OTHERS => '0'); py_in_r <= (OTHERS => '0');
            qx_out_r <= (OTHERS => '0'); qy_out_r <= (OTHERS => '0');
            busy_i <= '0'; done_level_r <= '0'; result_is_infinity_r <= '0';
            core_start <= '0';
        ELSIF RISING_EDGE(s_axi_aclk) THEN
            core_start <= '0';

            IF core_done = '1' THEN
                qx_out_r <= core_qx;
                qy_out_r <= core_qy;
                result_is_infinity_r <= core_result_is_infinity;
                done_level_r <= '1';
            END IF;
            busy_i <= core_busy;

            CASE axi_state IS
                WHEN IDLE =>
                    awready_i <= '0'; wready_i <= '0'; arready_i <= '0';
                    IF s_axi_awvalid = '1' AND s_axi_wvalid = '1' THEN
                        awaddr_r <= UNSIGNED(s_axi_awaddr);
                        wdata_r  <= s_axi_wdata;
                        awready_i <= '1';
                        wready_i  <= '1';
                        axi_state <= WRITE_ACT;
                    ELSIF s_axi_arvalid = '1' THEN
                        araddr_r <= UNSIGNED(s_axi_araddr);
                        arready_i <= '1';
                        axi_state <= READ_ACT;
                    END IF;

                WHEN WRITE_ACT =>
                    awready_i <= '0'; wready_i <= '0';
                    waddr_int := TO_INTEGER(awaddr_r);
                    CASE waddr_int IS
                        WHEN 16#00# =>
                            IF wdata_r(0) = '1' THEN
                                core_start   <= '1';
                                done_level_r <= '0';
                            END IF;
                        WHEN 16#10# => k_in_r(255 DOWNTO 224) <= UNSIGNED(wdata_r);
                        WHEN 16#14# => k_in_r(223 DOWNTO 192) <= UNSIGNED(wdata_r);
                        WHEN 16#18# => k_in_r(191 DOWNTO 160) <= UNSIGNED(wdata_r);
                        WHEN 16#1C# => k_in_r(159 DOWNTO 128) <= UNSIGNED(wdata_r);
                        WHEN 16#20# => k_in_r(127 DOWNTO 96)  <= UNSIGNED(wdata_r);
                        WHEN 16#24# => k_in_r(95 DOWNTO 64)   <= UNSIGNED(wdata_r);
                        WHEN 16#28# => k_in_r(63 DOWNTO 32)   <= UNSIGNED(wdata_r);
                        WHEN 16#2C# => k_in_r(31 DOWNTO 0)    <= UNSIGNED(wdata_r);
                        WHEN 16#30# => px_in_r(255 DOWNTO 224) <= UNSIGNED(wdata_r);
                        WHEN 16#34# => px_in_r(223 DOWNTO 192) <= UNSIGNED(wdata_r);
                        WHEN 16#38# => px_in_r(191 DOWNTO 160) <= UNSIGNED(wdata_r);
                        WHEN 16#3C# => px_in_r(159 DOWNTO 128) <= UNSIGNED(wdata_r);
                        WHEN 16#40# => px_in_r(127 DOWNTO 96)  <= UNSIGNED(wdata_r);
                        WHEN 16#44# => px_in_r(95 DOWNTO 64)   <= UNSIGNED(wdata_r);
                        WHEN 16#48# => px_in_r(63 DOWNTO 32)   <= UNSIGNED(wdata_r);
                        WHEN 16#4C# => px_in_r(31 DOWNTO 0)    <= UNSIGNED(wdata_r);
                        WHEN 16#50# => py_in_r(255 DOWNTO 224) <= UNSIGNED(wdata_r);
                        WHEN 16#54# => py_in_r(223 DOWNTO 192) <= UNSIGNED(wdata_r);
                        WHEN 16#58# => py_in_r(191 DOWNTO 160) <= UNSIGNED(wdata_r);
                        WHEN 16#5C# => py_in_r(159 DOWNTO 128) <= UNSIGNED(wdata_r);
                        WHEN 16#60# => py_in_r(127 DOWNTO 96)  <= UNSIGNED(wdata_r);
                        WHEN 16#64# => py_in_r(95 DOWNTO 64)   <= UNSIGNED(wdata_r);
                        WHEN 16#68# => py_in_r(63 DOWNTO 32)   <= UNSIGNED(wdata_r);
                        WHEN 16#6C# => py_in_r(31 DOWNTO 0)    <= UNSIGNED(wdata_r);
                        WHEN OTHERS => NULL; 
                    END CASE;
                    bvalid_i <= '1';
                    axi_state <= WRITE_RESP;

                WHEN WRITE_RESP =>
                    IF s_axi_bready = '1' THEN
                        bvalid_i <= '0';
                        axi_state <= IDLE;
                    END IF;

                WHEN READ_ACT =>
                    arready_i <= '0';
                    raddr_int := TO_INTEGER(araddr_r);
                    CASE raddr_int IS
                        WHEN 16#00# => rdata_i <= (OTHERS => '0');
                        WHEN 16#04# => rdata_i <= (2 => result_is_infinity_r, 1 => done_level_r,
                                                     0 => busy_i, OTHERS => '0');
                        WHEN 16#10# => rdata_i <= word_slice(k_in_r, 0);
                        WHEN 16#14# => rdata_i <= word_slice(k_in_r, 1);
                        WHEN 16#18# => rdata_i <= word_slice(k_in_r, 2);
                        WHEN 16#1C# => rdata_i <= word_slice(k_in_r, 3);
                        WHEN 16#20# => rdata_i <= word_slice(k_in_r, 4);
                        WHEN 16#24# => rdata_i <= word_slice(k_in_r, 5);
                        WHEN 16#28# => rdata_i <= word_slice(k_in_r, 6);
                        WHEN 16#2C# => rdata_i <= word_slice(k_in_r, 7);
                        WHEN 16#30# => rdata_i <= word_slice(px_in_r, 0);
                        WHEN 16#34# => rdata_i <= word_slice(px_in_r, 1);
                        WHEN 16#38# => rdata_i <= word_slice(px_in_r, 2);
                        WHEN 16#3C# => rdata_i <= word_slice(px_in_r, 3);
                        WHEN 16#40# => rdata_i <= word_slice(px_in_r, 4);
                        WHEN 16#44# => rdata_i <= word_slice(px_in_r, 5);
                        WHEN 16#48# => rdata_i <= word_slice(px_in_r, 6);
                        WHEN 16#4C# => rdata_i <= word_slice(px_in_r, 7);
                        WHEN 16#50# => rdata_i <= word_slice(py_in_r, 0);
                        WHEN 16#54# => rdata_i <= word_slice(py_in_r, 1);
                        WHEN 16#58# => rdata_i <= word_slice(py_in_r, 2);
                        WHEN 16#5C# => rdata_i <= word_slice(py_in_r, 3);
                        WHEN 16#60# => rdata_i <= word_slice(py_in_r, 4);
                        WHEN 16#64# => rdata_i <= word_slice(py_in_r, 5);
                        WHEN 16#68# => rdata_i <= word_slice(py_in_r, 6);
                        WHEN 16#6C# => rdata_i <= word_slice(py_in_r, 7);
                        WHEN 16#70# => rdata_i <= word_slice(qx_out_r, 0);
                        WHEN 16#74# => rdata_i <= word_slice(qx_out_r, 1);
                        WHEN 16#78# => rdata_i <= word_slice(qx_out_r, 2);
                        WHEN 16#7C# => rdata_i <= word_slice(qx_out_r, 3);
                        WHEN 16#80# => rdata_i <= word_slice(qx_out_r, 4);
                        WHEN 16#84# => rdata_i <= word_slice(qx_out_r, 5);
                        WHEN 16#88# => rdata_i <= word_slice(qx_out_r, 6);
                        WHEN 16#8C# => rdata_i <= word_slice(qx_out_r, 7);
                        WHEN 16#90# => rdata_i <= word_slice(qy_out_r, 0);
                        WHEN 16#94# => rdata_i <= word_slice(qy_out_r, 1);
                        WHEN 16#98# => rdata_i <= word_slice(qy_out_r, 2);
                        WHEN 16#9C# => rdata_i <= word_slice(qy_out_r, 3);
                        WHEN 16#A0# => rdata_i <= word_slice(qy_out_r, 4);
                        WHEN 16#A4# => rdata_i <= word_slice(qy_out_r, 5);
                        WHEN 16#A8# => rdata_i <= word_slice(qy_out_r, 6);
                        WHEN 16#AC# => rdata_i <= word_slice(qy_out_r, 7);
                        WHEN OTHERS => rdata_i <= (OTHERS => '0');
                    END CASE;
                    rvalid_i <= '1';
                    axi_state <= READ_RESP;

                WHEN READ_RESP =>
                    IF s_axi_rready = '1' THEN
                        rvalid_i <= '0';
                        axi_state <= IDLE;
                    END IF;

            END CASE;
        END IF;
    END PROCESS;

END ARCHITECTURE rtl;

