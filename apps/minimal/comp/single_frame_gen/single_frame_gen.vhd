library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SINGLE_FRAME_GEN is
    generic (
        DATA_WIDTH : natural := 64;
        -- Počet taktů (64bitových slov), ze kterých se skládá jeden pevný rámec
        FRAME_CYCLES : natural := 8
    );
    port (
        CLK       : in  std_logic;
        RESET     : in  std_logic;
        -- Jednorázový povel k odeslání jednoho rámce
        START     : in  std_logic;
        -- Indikace, že právě probíhá odesílání rámce
        BUSY      : out std_logic;
        -- Indikace dokončení jednoho rámce (drží do dalšího START nebo resetu)
        DONE      : out std_logic;

        -- Výstupní rozhraní MFB (zjednodušená kostra pro 1 region)
        MFB_DATA  : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        MFB_SOF   : out std_logic;
        MFB_EOF   : out std_logic;
        MFB_SRC_RDY : out std_logic;
        MFB_DST_RDY : in  std_logic;

        -- Doprovodná platnost na MVB (např. uplatněná při začátku rámce)
        MVB_VLD   : out std_logic
    );
end entity;

architecture RTL of SINGLE_FRAME_GEN is
    signal active_reg : std_logic := '0';
    signal done_reg   : std_logic := '0';
    signal beat_cnt   : natural range 0 to FRAME_CYCLES - 1 := 0;
begin

    process (CLK)
    begin
        if rising_edge(CLK) then
            if RESET = '1' then
                active_reg <= '0';
                done_reg   <= '0';
                beat_cnt   <= 0;
            else
                if START = '1' and active_reg = '0' then
                    active_reg <= '1';
                    done_reg   <= '0';
                    beat_cnt   <= 0;
                elsif active_reg = '1' then
                    -- Posun nastává pouze při potvrzeném přenosu (SRC_RDY='1' a DST_RDY='1')
                    if MFB_DST_RDY = '1' then
                        if beat_cnt = FRAME_CYCLES - 1 then
                            active_reg <= '0';
                            done_reg   <= '1';
                            beat_cnt   <= 0;
                        else
                            beat_cnt <= beat_cnt + 1;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    BUSY        <= active_reg;
    DONE        <= done_reg;
    MFB_SRC_RDY <= active_reg;

    -- SOF platí na prvním taktu rámce (beat_cnt = 0), EOF na posledním taktu
    MFB_SOF     <= '1' when (active_reg = '1' and beat_cnt = 0) else '0';
    MFB_EOF     <= '1' when (active_reg = '1' and beat_cnt = FRAME_CYCLES - 1) else '0';
    MVB_VLD     <= '1' when (active_reg = '1' and beat_cnt = 0) else '0';

    -- Pevný testovací obsah rámce (lze naplnit pevnou hlavičkou a payloadem)
    MFB_DATA    <= std_logic_vector(to_unsigned(16#11223344#, DATA_WIDTH)) when active_reg = '1'
                   else (others => '0');

end architecture;