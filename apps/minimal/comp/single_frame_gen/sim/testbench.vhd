library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TESTBENCH is
end entity;

architecture BEHAVIORAL of TESTBENCH is
    constant CLK_PERIOD   : time    := 10 ns;
    constant DATA_WIDTH   : natural := 512; -- 1 region * 8 bloků * 8 položek * 8 bitů
    constant SOF_POS_W    : natural := 3;   -- log2(8)
    constant EOF_POS_W    : natural := 6;   -- log2(64)
    constant FRAME_CYCLES : natural := 2;   -- test víceslovního rámce (např. 128 B)

    signal clk          : std_logic := '0';
    signal reset        : std_logic := '1';
    signal start        : std_logic := '0';
    signal busy         : std_logic;
    signal done         : std_logic;

    signal mfb_data     : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal mfb_sof      : std_logic_vector(0 downto 0);
    signal mfb_eof      : std_logic_vector(0 downto 0);
    signal mfb_src_rdy  : std_logic;
    signal mfb_dst_rdy  : std_logic := '1';
    signal mvb_vld      : std_logic;
begin

    -- Generování hodinového signálu
    clk <= not clk after CLK_PERIOD / 2;

    -- Instance testované komponenty
    uut : entity work.SINGLE_FRAME_GEN
        generic map (
            DATA_WIDTH   => DATA_WIDTH,
            FRAME_CYCLES => FRAME_CYCLES
        )
        port map (
            CLK         => clk,
            RESET       => reset,
            START       => start,
            BUSY        => busy,
            DONE        => done,
            MFB_DATA    => mfb_data,
            MFB_SOF     => mfb_sof(0),
            MFB_EOF     => mfb_eof(0),
            MFB_SRC_RDY => mfb_src_rdy,
            MFB_DST_RDY => mfb_dst_rdy,
            MVB_VLD     => mvb_vld
        );

    -- Stimulační proces
    stim_proc : process
    begin
        -- 1. Počáteční reset
        reset       <= '1';
        start       <= '0';
        mfb_dst_rdy <= '1';
        wait for 3 * CLK_PERIOD;

        reset <= '0';
        wait for 2 * CLK_PERIOD;

        -- 2. Spuštění jednoho rámce za plné připravenosti příjemce (DST_RDY = '1')
        start <= '1';
        wait for CLK_PERIOD;
        start <= '0';

        -- Počkáme na dokončení prvního rámce
        wait until done = '1';
        wait for 3 * CLK_PERIOD;

        -- 3. Druhý rámec s umělým pozastavením uprostřed (backpressure: DST_RDY = '0')
        mfb_dst_rdy <= '1';
        start       <= '1';
        wait for CLK_PERIOD;
        start       <= '0';

        -- Po prvním taktu stáhneme DST_RDY na '0' na 3 takty
        wait for CLK_PERIOD;
        mfb_dst_rdy <= '0';
        wait for 3 * CLK_PERIOD;

        -- Obnovíme příjem (DST_RDY = '1') a necháme rámec dokončit
        mfb_dst_rdy <= '1';
        wait until done = '1';
        wait for 4 * CLK_PERIOD;

        assert false report "Simulace dokoncena" severity failure;
    end process;

end architecture;