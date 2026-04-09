library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_pulse_dds is
end entity tb_pulse_dds;

architecture sim of tb_pulse_dds is
    constant CFG_CLK_PERIOD : time := 20 ns;
    constant VCO_PERIOD     : time := 32 ns;  -- 32 phases -> pas de 1 ns

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';
    signal vcoout   : std_logic_vector(31 downto 0) := (others => '0');
    signal freq     : std_logic_vector(9 downto 0)  := (others => '0');
    signal phase    : std_logic_vector(4 downto 0)  := (others => '0');
    signal z        : std_logic;
    signal z_shift  : std_logic;
begin

    dut : entity work.pulse_dds
        port map (
            clk     => clk,
            rst_n   => rst_n,
            vcoout  => vcoout,
            freq    => freq,
            phase   => phase,
            z       => z,
            z_shift => z_shift
        );

    -- Horloge de configuration / accumulateurs
    clk <= not clk after CFG_CLK_PERIOD / 2;

    -- Génération des 32 phases du VCO
    gen_vco : for i in 0 to 31 generate
        phase_gen_p : process
        begin
            vcoout(i) <= '0';
            wait for (VCO_PERIOD / 32) * i;
            loop
                vcoout(i) <= '1';
                wait for VCO_PERIOD / 2;
                vcoout(i) <= '0';
                wait for VCO_PERIOD / 2;
            end loop;
        end process;
    end generate;

    stim_proc : process
    begin
        -- Reset
        rst_n <= '0';
        freq  <= std_logic_vector(to_unsigned(32, 10));
        phase <= std_logic_vector(to_unsigned(0, 5));
        wait for 100 ns;
        rst_n <= '1';

        -- Cas 1 : pas de décalage de phase
        wait for 1 us;

        -- Cas 2 : décalage de 4 pas de phase
        phase <= std_logic_vector(to_unsigned(4, 5));
        wait for 1 us;

        -- Cas 3 : décalage de 12 pas de phase
        phase <= std_logic_vector(to_unsigned(12, 5));
        wait for 1 us;

        -- Cas 4 : augmentation de la fréquence
        freq <= std_logic_vector(to_unsigned(64, 10));
        wait for 1 us;

        -- Cas 5 : fréquence différente + autre phase
        freq  <= std_logic_vector(to_unsigned(48, 10));
        phase <= std_logic_vector(to_unsigned(20, 5));
        wait for 1 us;

        assert false report "Fin de simulation" severity failure;
    end process;

end architecture sim;
