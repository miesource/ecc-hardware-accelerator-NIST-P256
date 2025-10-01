
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_mod_add IS
    PORT (
        a_in : IN  UNSIGNED(W-1 DOWNTO 0);
        b_in : IN  UNSIGNED(W-1 DOWNTO 0);
        m_out : OUT UNSIGNED(W-1 DOWNTO 0)
    );
END ENTITY fp_mod_add;

ARCHITECTURE dataflow OF fp_mod_add IS
    SIGNAL sum_direct : UNSIGNED(W DOWNTO 0);
    SIGNAL sum_reduced : UNSIGNED(W DOWNTO 0);
BEGIN

    sum_direct  <= ('0' & a_in) + ('0' & b_in);
    sum_reduced <= sum_direct - ('0' & P_MOD);
    m_out <= sum_direct(W-1 DOWNTO 0)  WHEN sum_reduced(W) = '1' ELSE
              sum_reduced(W-1 DOWNTO 0);

END ARCHITECTURE dataflow;

