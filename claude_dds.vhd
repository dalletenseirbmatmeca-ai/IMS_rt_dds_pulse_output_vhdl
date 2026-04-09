--------------------------------------------------------------------------------
-- Pulse Output DDS
-- Description schématique :
--   FREQ_GEN : accumulateur fréquence 10 bits + MUX 32:1 + D-FF -> Z
--   PHASE_GEN : accumulateur phase 5 bits + MUX 32:1 + D-FF -> Z_SHIFT
--------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity claude_dds is
    port (
        CLK     : in  std_logic;
        RST     : in  std_logic;
        VCOOUT  : in  std_logic_vector(31 downto 0);
        FREQ    : in  std_logic_vector(9 downto 0);
        PHASE   : in  std_logic_vector(4 downto 0);
        Z       : out std_logic;
        Z_SHIFT : out std_logic
    );
end entity claude_dds;

architecture rtl of claude_dds is

    -- FREQ_GEN signals
    signal freq_reg      : unsigned(9 downto 0);
    signal freq_add      : unsigned(9 downto 0);
    signal mux_sel_freq  : integer range 0 to 31;
    signal mux_out_freq  : std_logic;

    -- PHASE_GEN signals
    signal phase_reg     : unsigned(4 downto 0);
    signal phase_add     : unsigned(4 downto 0);
    signal mux_sel_phase : integer range 0 to 31;
    signal mux_out_phase : std_logic;

begin

    ---------------------------------------------------------------------------
    -- FREQ_GEN : 10-bit accumulator
    ---------------------------------------------------------------------------
    -- 10-bit adder
    freq_add <= freq_reg + unsigned(FREQ);

    -- 10-bit register
    process (CLK, RST)
    begin
        if RST = '1' then
            freq_reg <= (others => '0');
        elsif rising_edge(CLK) then
            freq_reg <= freq_add;
        end if;
    end process;

    -- 32-to-1 MUX : top 5 bits of freq accumulator select one VCOOUT bit
    mux_sel_freq <= to_integer(freq_reg(9 downto 5));
    mux_out_freq <= VCOOUT(mux_sel_freq);

    -- D flip-flop -> Z
    process (CLK, RST)
    begin
        if RST = '1' then
            Z <= '0';
        elsif rising_edge(CLK) then
            Z <= mux_out_freq;
        end if;
    end process;

    ---------------------------------------------------------------------------
    -- PHASE_GEN : 5-bit accumulator
    ---------------------------------------------------------------------------
    -- 5-bit adder
    phase_add <= phase_reg + unsigned(PHASE);

    -- 5-bit register
    process (CLK, RST)
    begin
        if RST = '1' then
            phase_reg <= (others => '0');
        elsif rising_edge(CLK) then
            phase_reg <= phase_add;
        end if;
    end process;

    -- 32-to-1 MUX : (freq top 5 bits + phase accumulator) select one VCOOUT bit
    mux_sel_phase <= to_integer(freq_reg(9 downto 5) + phase_reg);
    mux_out_phase <= VCOOUT(mux_sel_phase);

    -- D flip-flop -> Z_SHIFT
    process (CLK, RST)
    begin
        if RST = '1' then
            Z_SHIFT <= '0';
        elsif rising_edge(CLK) then
            Z_SHIFT <= mux_out_phase;
        end if;
    end process;

end architecture rtl;
