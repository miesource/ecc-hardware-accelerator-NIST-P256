
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_mod_sub IS
    PORT (
        a_in : IN  UNSIGNED(W-1 DOWNTO 0);
        b_in : IN  UNSIGNED(W-1 DOWNTO 0);
        m_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY fp_mod_sub;

ARCHITECTURE dataflow OF fp_mod_sub IS
    SIGNAL diff_direct : UNSIGNED(W DOWNTO 0);
    SIGNAL diff_plus_p : UNSIGNED(W DOWNTO 0);
BEGIN

    diff_direct <= ('0' & a_in) - ('0' & b_in);
    diff_plus_p <= diff_direct + ('0' & P_MOD);
    m_out <= diff_direct(W-1 DOWNTO 0) WHEN diff_direct(W) = '0' ELSE
              diff_plus_p(W-1 DOWNTO 0);

END ARCHITECTURE dataflow;

