library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TESTBENCH is
end entity;

architecture BEHAVIORAL of TESTBENCH is
    constant CLK_PERIOD : time := 10 ns;

    signal clk     : std_logic := '0';
    signal reset   : std_logic := '1';
    signal pkt_inc : std_logic := '0';
    signal pkt_clr : std_logic := '0';
    signal pkt_cnt : std_logic_vector(31 downto 0);
begin

    -- Generování hodinového signálu
    clk <= not clk after CLK_PERIOD / 2;

    -- Instance testované komponenty
    uut : entity work.PKT_COUNTER
        generic map (
            DATA_WIDTH => 32
        )
        port map (
            CLK     => clk,
            RESET   => reset,
            PKT_INC => pkt_inc,
            PKT_CLR => pkt_clr,
            PKT_CNT => pkt_cnt
        );

    -- Stimulační proces pro otestování všech scénářů
    stim_proc : process
    begin
        -- 1. Reset aktivní -> čítač musí být 0
        reset   <= '1';
        pkt_inc <= '0';
        pkt_clr <= '0';
        wait for 3 * CLK_PERIOD;

        reset <= '0';
        wait for 2 * CLK_PERIOD;

        -- 2. Platný přenos konce rámce (EOF + SRC_RDY + DST_RDY -> pkt_inc = '1')
        -- Pošleme 3 platné impulsy -> pkt_cnt by měl vzrůst na 3
        for i in 1 to 3 loop
            pkt_inc <= '1';
            wait for CLK_PERIOD;
            pkt_inc <= '0';
            wait for CLK_PERIOD;
        end loop;

        -- 3. Neplatný takt / backpressure (DST_RDY = '0' nebo SRC_RDY = '0')
        -- V logice pkt_inc to znamená, že pkt_inc zůstane '0' -> čítač nesmí vzrůst
        pkt_inc <= '0';
        wait for 4 * CLK_PERIOD;

        -- 4. Další platný přenos -> pkt_cnt by měl vzrůst na 4
        pkt_inc <= '1';
        wait for CLK_PERIOD;
        pkt_inc <= '0';
        wait for 2 * CLK_PERIOD;

        -- 5. Synchronní nulování přes PKT_CLR -> pkt_cnt musí spadnout na 0
        pkt_clr <= '1';
        wait for CLK_PERIOD;
        pkt_clr <= '0';
        wait for 2 * CLK_PERIOD;

        -- 6. Znovu test resetu RESET = '1'
        pkt_inc <= '1';
        wait for CLK_PERIOD;
        pkt_inc <= '0';
        reset   <= '1';
        wait for 2 * CLK_PERIOD;
        reset   <= '0';

        wait for 5 * CLK_PERIOD;
        assert false report "Simulace dokoncena" severity failure;
    end process;

end architecture;