-- mi_regs.vhd: Component with 3 MI32 registers

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity MI_REGS is
    generic (
        DATA_WIDTH : natural := 32;
        ADDR_WIDTH : natural := 32
    );
    port (
        -- Hodiny a synchronní reset
        CLK     : in  std_logic;
        RESET   : in  std_logic;

        -- Rozhraní sběrnice MI32
        MI_DWR  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        MI_ADDR : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
        MI_RD   : in  std_logic;
        MI_WR   : in  std_logic;
        MI_BE   : in  std_logic_vector((DATA_WIDTH/8)-1 downto 0);
        MI_DRD  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        MI_ARDY : out std_logic;
        MI_DRDY : out std_logic;

        -- Pocitadlo paketu
        PKT_CNT : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity;

architecture FULL of MI_REGS is

    -- Interní registry
    signal reg_0x0 : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal reg_0x4 : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal reg_0x8 : std_logic_vector(DATA_WIDTH-1 downto 0);

begin

    -- Okamžité potvrzení adresy při požadavku na čtení nebo zápis
    MI_ARDY <= MI_RD or MI_WR;

    -----------------------------------------------------------------
    -- Zápis
    -- Registr 0x0 (Write-Only) a Registr 0x8 (Read/Write)
    write_regs_p : process (CLK)
    begin
        if rising_edge(CLK) then
            if (RESET = '1') then
                reg_0x0 <= (others => '0');
                reg_0x8 <= (others => '0');
            elsif (MI_WR = '1') then
                case MI_ADDR(3 downto 0) is
                    when x"0" =>
                        -- Zápis do registru na adrese 0x0 s ohledem na Byte Enable (MI_BE)
                        for i in 0 to (DATA_WIDTH/8)-1 loop
                            if (MI_BE(i) = '1') then
                                -- Zápis příslušného bajtu do registru 0x0
                                reg_0x0((i+1)*8-1 downto i*8) <= MI_DWR((i+1)*8-1 downto i*8);
                            end if;
                        end loop;

                    when x"8" =>
                        -- Zápis do registru na adrese 0x8 s ohledem na Byte Enable (MI_BE)
                        for i in 0 to (DATA_WIDTH/8)-1 loop
                            if (MI_BE(i) = '1') then
                                -- Zápis příslušného bajtu do registru 0x8
                                reg_0x8((i+1)*8-1 downto i*8) <= MI_DWR((i+1)*8-1 downto i*8);
                            end if;
                        end loop;

                    when others =>
                        -- Zápis na adresu 0x4 (Read-Only) nebo jinou adresu se ignoruje
                        null;
                end case;
            end if;
        end if;
    end process;

    -----------------------------------------------------------------
    -- Obsah registru 0x4 (Read-Only)
    -- Bity 31 downto 16 kopírují bity 31 downto 16 z reg_0x0,
    -- bity 15 downto 0 mají pevnou hodnotu 0xCAFE.
    reg_0x4 <= reg_0x0(31 downto 16) & x"CAFE";

    -----------------------------------------------------------------
    -- Čtení
    -- Registr 0x0 je pouze pro zápis (při čtení vrací 0),
    -- číst lze pouze z adres 0x4 a 0x8.
    read_regs_p : process (CLK)
    begin
        if rising_edge(CLK) then
            -- Inicializace výstupních signálů při čtení
            if (RESET = '1') then
                MI_DRDY <= '0';
                MI_DRD  <= (others => '0');
            else
                MI_DRDY <= MI_RD;
                MI_DRD  <= (others => '0');

                if (MI_RD = '1') then
                    case MI_ADDR(3 downto 0) is
                        when x"4" =>
                            MI_DRD <= reg_0x4;
                        when x"8" =>
                            MI_DRD <= reg_0x8;
                        when x"c" =>
                            MI_DRD <= PKT_CNT;
                        when others =>
                            -- Adresa 0x0 je Write-Only -> při čtení vrací nuly
                            MI_DRD <= (others => '0');
                    end case;
                end if;
            end if;
        end if;
    end process;

end architecture;