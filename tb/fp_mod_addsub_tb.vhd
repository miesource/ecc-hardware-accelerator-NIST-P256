
-- Copyright 2025 M. I. E. ARDJOUNE
-- SPDX-License-Identifier: Apache-2.0

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE work.fp_pkg.ALL;

ENTITY fp_mod_addsub_tb IS
END ENTITY fp_mod_addsub_tb;

ARCHITECTURE sim OF fp_mod_addsub_tb IS
    SIGNAL a, b, add_out, sub_out : UNSIGNED(W-1 DOWNTO 0);
    SIGNAL errors : INTEGER := 0;
BEGIN

    ADDER : ENTITY work.fp_mod_add
        PORT MAP (a_in => a, b_in => b, m_out => add_out);

    SUBTRACTOR : ENTITY work.fp_mod_sub
        PORT MAP (a_in => a, b_in => b, m_out => sub_out);

    STIM : PROCESS
        PROCEDURE check_add(av, bv : UNSIGNED(W-1 DOWNTO 0);
                             expected : UNSIGNED(W-1 DOWNTO 0);
                             name : STRING) IS
        BEGIN
            a <= av; b <= bv;
            WAIT FOR 1 ns;
            IF add_out = expected THEN
                REPORT "[PASS] add " & name;
            ELSE
                REPORT "[FAIL] add " & name SEVERITY ERROR;
                errors <= errors + 1;
            END IF;
        END PROCEDURE;

        PROCEDURE check_sub(av, bv : UNSIGNED(W-1 DOWNTO 0);
                             expected : UNSIGNED(W-1 DOWNTO 0);
                             name : STRING) IS
        BEGIN
            a <= av; b <= bv;
            WAIT FOR 1 ns;
            IF sub_out = expected THEN
                REPORT "[PASS] sub " & name;
            ELSE
                REPORT "[FAIL] sub " & name SEVERITY ERROR;
                errors <= errors + 1;
            END IF;
        END PROCEDURE;

        VARIABLE zero, one, p_minus_1 : UNSIGNED(W-1 DOWNTO 0);
    BEGIN
        zero := (OTHERS => '0');
        one := (0 => '1', OTHERS => '0');
        p_minus_1 := P_MOD - 1;

        check_add(one, one, TO_UNSIGNED(2, W), "1+1=2");
        check_add(p_minus_1, one, zero, "(p-1)+1=0");
        check_add(p_minus_1, p_minus_1, P_MOD - 2, "(p-1)+(p-1)=p-2");

        check_sub(one, one, zero, "1-1=0");
        check_sub(zero, one, p_minus_1, "0-1=p-1");
        check_sub(p_minus_1, p_minus_1, zero, "(p-1)-(p-1)=0");

        IF errors = 0 THEN
            REPORT "ALL TESTS PASSED (fp_mod_add / fp_mod_sub)";
        ELSE
            REPORT INTEGER'IMAGE(errors) & " TEST(S) FAILED" SEVERITY ERROR;
        END IF;

        STD.ENV.STOP;
        WAIT;
    END PROCESS;

END ARCHITECTURE sim;

