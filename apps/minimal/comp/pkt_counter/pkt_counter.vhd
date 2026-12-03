library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PKT_COUNTER is
    generic (
        DATA_WIDTH : natural := 64
    );
    port (
        CLK        : in  std_logic;
        RESET      : in  std_logic;
        -- Inkrementace o 1 takt (např. platný EOF se SRC_RDY and DST_RDY)
        PKT_INC    : in  std_logic;
        -- Volitelný synchronní nulovací impuls (např. z řídicího registru)
        PKT_CLR    : in  std_logic := '0';
        -- Aktuální hodnota čítače
        PKT_CNT    : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity;

architecture FULL of PKT_COUNTER is
    signal cnt_reg : unsigned(DATA_WIDTH - 1 downto 0) := (others => '0');
begin

    process (CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' or PKT_CLR = '1' then
                cnt_reg <= (others => '0');
            elsif PKT_INC = '1' then
                cnt_reg <= cnt_reg + 1;
            end if;
        end if;
    end process;

    PKT_CNT <= std_logic_vector(cnt_reg);

end architecture;