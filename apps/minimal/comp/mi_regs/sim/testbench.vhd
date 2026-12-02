library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TESTBENCH is
end entity;

architecture BEHAVIORAL of TESTBENCH is

    constant CLK_PERIOD : time := 10 ns;
    constant DATA_WIDTH : natural := 32;
    constant ADDR_WIDTH : natural := 32;

    signal clk     : std_logic := '0';
    signal reset   : std_logic := '1';

    signal mi_dwr  : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');
    signal mi_addr : std_logic_vector(ADDR_WIDTH-1 downto 0) := (others => '0');
    signal mi_rd   : std_logic := '0';
    signal mi_wr   : std_logic := '0';
    signal mi_be   : std_logic_vector((DATA_WIDTH/8)-1 downto 0) := (others => '1');
    signal mi_drd  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal mi_ardy : std_logic;
    signal mi_drdy : std_logic;

    -- Pomocná procedura pro zápis na sběrnici MI32
    procedure mi_write(
        constant addr : in  std_logic_vector(31 downto 0);
        constant data : in  std_logic_vector(31 downto 0);
        constant be   : in  std_logic_vector(3 downto 0);
        signal s_addr : out std_logic_vector(31 downto 0);
        signal s_dwr  : out std_logic_vector(31 downto 0);
        signal s_be   : out std_logic_vector(3 downto 0);
        signal s_wr   : out std_logic
    ) is
    begin
        s_addr <= addr;
        s_dwr  <= data;
        s_be   <= be;
        s_wr   <= '1';
        wait for CLK_PERIOD;
        while mi_ardy = '0' loop
            wait for CLK_PERIOD;
        end loop;
        s_wr   <= '0';
        s_addr <= (others => '0');
        s_dwr  <= (others => '0');
    end procedure;

    -- Pomocná procedura pro čtení ze sběrnice MI32
    procedure mi_read(
        constant addr : in  std_logic_vector(31 downto 0);
        signal s_addr : out std_logic_vector(31 downto 0);
        signal s_rd   : out std_logic
    ) is
    begin
        s_addr <= addr;
        s_rd   <= '1';
        wait for CLK_PERIOD;
        while mi_ardy = '0' loop
            wait for CLK_PERIOD;
        end loop;
        s_rd   <= '0';
        s_addr <= (others => '0');
    end procedure;

begin

    -- Instanciace testované komponenty
    uut : entity work.MI_REGS
        generic map (
            DATA_WIDTH => DATA_WIDTH,
            ADDR_WIDTH => ADDR_WIDTH
        )
        port map (
            CLK     => clk,
            RESET   => reset,
            MI_DWR  => mi_dwr,
            MI_ADDR => mi_addr,
            MI_RD   => mi_rd,
            MI_WR   => mi_wr,
            MI_BE   => mi_be,
            MI_DRD  => mi_drd,
            MI_ARDY => mi_ardy,
            MI_DRDY => mi_drdy
        );

    -- Generátor hodinového signálu
    clk_gen_p : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Hlavní testovací proces
    stim_p : process
    begin
        -- 1. Inicializace a uvolnění resetu
        reset <= '1';
        wait for 5 * CLK_PERIOD;
        wait until rising_edge(clk);
        reset <= '0';
        wait for 2 * CLK_PERIOD;

        -- 2. Čtení z adresy 0x4 po resetu -> očekáváme 0x0000CAFE
        mi_read(x"00000004", mi_addr, mi_rd);
        assert (mi_drdy = '1' and mi_drd = x"0000CAFE")
            report "Chyba: Po resetu nema registr 0x4 hodnotu 0x0000CAFE!" severity error;
        wait for CLK_PERIOD;

        -- 3. Zápis 0xABCD1234 na adresu 0x0 (Write-Only registr)
        mi_write(x"00000000", x"ABCD1234", "1111", mi_addr, mi_dwr, mi_be, mi_wr);
        wait for CLK_PERIOD;

        -- 4. Pokus o čtení z adresy 0x0 -> měl by vrátit 0x00000000 (je pouze pro zápis)
        mi_read(x"00000000", mi_addr, mi_rd);
        assert (mi_drdy = '1' and mi_drd = x"00000000")
            report "Chyba: Registr 0x0 ma byt pouze pro zapis, ale vraci nenulova data!" severity error;
        wait for CLK_PERIOD;

        -- 5. Čtení z adresy 0x4 -> bity 31..16 z 0x0 (0xABCD) & 0xCAFE = 0xABCDCAFE
        mi_read(x"00000004", mi_addr, mi_rd);
        assert (mi_drdy = '1' and mi_drd = x"ABCDCAFE")
            report "Chyba: Registr 0x4 neobsahuje ocekavanou hodnotu 0xABCDCAFE!" severity error;
        wait for CLK_PERIOD;

        -- 6. Pokus o zápis na adresu 0x4 (Read-Only) -> nesmí přepsat obsah
        mi_write(x"00000004", x"FFFFFFFF", "1111", mi_addr, mi_dwr, mi_be, mi_wr);
        mi_read(x"00000004", mi_addr, mi_rd);
        assert (mi_drdy = '1' and mi_drd = x"ABCDCAFE")
            report "Chyba: Read-only registr 0x4 byl prepsan!" severity error;
        wait for CLK_PERIOD;

        -- 7. Zápis a čtení na adrese 0x8 (Read/Write registr)
        mi_write(x"00000008", x"11223344", "1111", mi_addr, mi_dwr, mi_be, mi_wr);
        mi_read(x"00000008", mi_addr, mi_rd);
        assert (mi_drdy = '1' and mi_drd = x"11223344")
            report "Chyba: Registr 0x8 nevrátil zapsanou hodnotu 0x11223344!" severity error;
        wait for 3 * CLK_PERIOD;

        report "--- Simulace uspesna ---" severity note;
        wait;
    end process;

end architecture;