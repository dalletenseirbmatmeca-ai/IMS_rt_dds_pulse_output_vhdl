--------------------------------------------------------------------------------
-- Testbench for Pulse Output DDS
--------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity claude_dds_tb is
end entity claude_dds_tb;

architecture sim of claude_dds_tb is

    constant CLK_PERIOD : time := 10 ns;

    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal vcoout  : std_logic_vector(31 downto 0) := (others => '0');
    signal freq    : std_logic_vector(9 downto 0)  := (others => '0');
    signal phase   : std_logic_vector(4 downto 0)  := (others => '0');
    signal z       : std_logic;
    signal z_shift : std_logic;

    -- VCO simulation: 32-phase ring counter
    signal vco_phase : unsigned(4 downto 0) := (others => '0');
    constant VCO_PERIOD : time := 2 ns;  -- VCO toggle period per phase step

begin

    ---------------------------------------------------------------------------
    -- DUT instantiation
    ---------------------------------------------------------------------------
    DUT : entity work.claude_dds
        port map (
            CLK     => clk,
            RST     => rst,
            VCOOUT  => vcoout,
            FREQ    => freq,
            PHASE   => phase,
            Z       => z,
            Z_SHIFT => z_shift
        );

    ---------------------------------------------------------------------------
    -- System clock generation
    ---------------------------------------------------------------------------
    clk <= not clk after CLK_PERIOD / 2;

    ---------------------------------------------------------------------------
    -- VCO output generation : 32 phases with rotating pattern
    -- Each bit i of VCOOUT represents the i-th phase of the VCO.
    -- A simple model: bit i is high when vco_phase is in [i, i+15] mod 32
    ---------------------------------------------------------------------------
    p_vco : process
    begin
        loop
            vco_phase <= vco_phase + 1;
            for i in 0 to 31 loop
                -- Each phase output is a square wave shifted by i steps
                if ((32 + to_integer(vco_phase) - i) mod 32) < 16 then
                    vcoout(i) <= '1';
                else
                    vcoout(i) <= '0';
                end if;
            end loop;
            wait for VCO_PERIOD;
        end loop;
    end process;

    ---------------------------------------------------------------------------
    -- Stimulus
    ---------------------------------------------------------------------------
    p_stim : process
    begin
        -- Reset
        rst   <= '1';
        freq  <= (others => '0');
        phase <= (others => '0');
        wait for 5 * CLK_PERIOD;
        rst <= '0';
        wait for 2 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- Test 1 : FREQ = 32 (step of 1 in the MUX select every clock)
        --          PHASE = 0
        -----------------------------------------------------------------------
        freq  <= std_logic_vector(to_unsigned(32, 10));   -- 32 = 1 << 5
        phase <= std_logic_vector(to_unsigned(0, 5));
        wait for 200 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- Test 2 : FREQ = 64 (step of 2 in MUX select)
        --          PHASE = 0
        -----------------------------------------------------------------------
        freq  <= std_logic_vector(to_unsigned(64, 10));
        phase <= std_logic_vector(to_unsigned(0, 5));
        wait for 200 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- Test 3 : FREQ = 32, PHASE = 8 (quarter-cycle shift)
        -----------------------------------------------------------------------
        freq  <= std_logic_vector(to_unsigned(32, 10));
        phase <= std_logic_vector(to_unsigned(8, 5));
        wait for 200 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- Test 4 : FREQ = 96 (step of 3), PHASE = 16 (half-cycle shift)
        -----------------------------------------------------------------------
        freq  <= std_logic_vector(to_unsigned(96, 10));
        phase <= std_logic_vector(to_unsigned(16, 5));
        wait for 200 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- Test 5 : FREQ = 512 (fast, step of 16), PHASE = 4
        -----------------------------------------------------------------------
        freq  <= std_logic_vector(to_unsigned(512, 10));
        phase <= std_logic_vector(to_unsigned(4, 5));
        wait for 200 * CLK_PERIOD;

        -----------------------------------------------------------------------
        -- End of simulation
        -----------------------------------------------------------------------
        report "Simulation finished successfully." severity note;
        wait;
    end process;

end architecture sim;
