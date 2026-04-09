library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pulse_dds is
    port (
        clk      : in  std_logic;  -- horloge de mise a jour des accumulateurs
        rst_n    : in  std_logic;
        vcoout   : in  std_logic_vector(31 downto 0);
        freq     : in  std_logic_vector(9 downto 0);
        phase    : in  std_logic_vector(4 downto 0);
        z        : out std_logic;
        z_shift  : out std_logic
    );
end entity pulse_dds;

architecture rtl of pulse_dds is
    signal freq_acc       : unsigned(9 downto 0) := (others => '0');
    signal phase_sel_reg  : unsigned(4 downto 0) := (others => '0');

    signal sel_freq       : unsigned(4 downto 0);
    signal freq_clk_sel   : std_logic;
    signal phase_clk_sel  : std_logic;

    signal z_ff           : std_logic := '0';
    signal z_shift_ff     : std_logic := '0';
begin

    -- Interprétation retenue du schéma :
    --   * accumulateur de fréquence sur 10 bits
    --   * les 5 MSB sélectionnent une des 32 phases de VCOOUT
    --   * le bloc PHASE_GEN ajoute un décalage de phase fixe à cette phase courante
    sel_freq <= freq_acc(9 downto 5);

    -- MUX 32 -> 1 (sélection de phase de référence)
    freq_clk_sel  <= vcoout(to_integer(sel_freq));
    phase_clk_sel <= vcoout(to_integer(phase_sel_reg));

    -- Registres / accumulateurs de contrôle
    process(clk, rst_n)
    begin
        if rst_n = '0' then
            freq_acc      <= (others => '0');
            phase_sel_reg <= (others => '0');
        elsif rising_edge(clk) then
            freq_acc      <= freq_acc + unsigned(freq);
            phase_sel_reg <= freq_acc(9 downto 5) + unsigned(phase);
        end if;
    end process;

    -- FF de sortie du bloc FREQ_GEN.
    -- Le schéma est ambigu sur la rétroaction D/Q' ; ici on l'interprète
    -- comme un basculement (équivalent T-FF) afin de produire Z.
    process(freq_clk_sel, rst_n)
    begin
        if rst_n = '0' then
            z_ff <= '0';
        elsif rising_edge(freq_clk_sel) then
            z_ff <= not z_ff;
        end if;
    end process;

    -- Bloc PHASE_GEN : ré-échantillonnage de Z avec une phase choisie.
    process(phase_clk_sel, rst_n)
    begin
        if rst_n = '0' then
            z_shift_ff <= '0';
        elsif rising_edge(phase_clk_sel) then
            z_shift_ff <= z_ff;
        end if;
    end process;

    z       <= z_ff;
    z_shift <= z_shift_ff;

end architecture rtl;
