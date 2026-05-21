library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- bude generovat H_sync a V_sync signaly atd.

entity VidTimGen is
port(
    clk             :   in std_logic;
    reset           :   in std_logic;
    h_sync          :   out std_logic;
    v_sync          :   out std_logic;
    x               :   out integer range 0 to 800;
    y               :   out integer range 0 to 525;
    video_valid     :   out std_logic
);
end entity VidTimGen;

architecture behavioral of VidTimGen is
    --H constant
    constant H_VISIBLE      :   integer := 640;
    constant H_FRONT_PORCH  :   integer := 16;
    constant H_SYNC_WIDTH   :   integer := 96;
    constant H_BACK_PORCH   :   integer := 48;
    constant H_TOTAL        :   integer := H_VISIBLE + H_FRONT_PORCH + H_SYNC_WIDTH + H_BACK_PORCH;

    constant H_SYNC_START   :   integer := H_VISIBLE + H_FRONT_PORCH;
    constant H_SYNC_END     :   integer := H_VISIBLE + H_FRONT_PORCH + H_SYNC_WIDTH;
    --V constant
    constant V_VISIBLE      :   integer := 480;
    constant V_FRONT_PORCH  :   integer := 10;
    constant V_SYNC_WIDTH   :   integer := 2;
    constant V_BACK_PORCH   :   integer := 33;
    constant V_TOTAL        :   integer := V_VISIBLE + V_FRONT_PORCH + V_SYNC_WIDTH + V_BACK_PORCH;

    constant V_SYNC_START   :   integer := V_VISIBLE + V_FRONT_PORCH;
    constant V_SYNC_END     :   integer := V_VISIBLE + V_FRONT_PORCH + V_SYNC_WIDTH;

    --counters
    signal H_counter : integer range 0 to H_TOTAL := 0;
    signal V_counter : integer range 0 to V_TOTAL := 0;

    --blank signaly
    signal h_blank  : std_logic := '0';
    signal v_blank  : std_logic := '0';
    
    --sync signaly
    signal h_sync_sig : std_logic := '0';
    signal v_sync_sig : std_logic := '0';


begin

--zapis sync signalu
h_sync <= h_sync_sig;
v_sync <= v_sync_sig;

--validace video signalu
video_valid <= NOT v_blank AND NOT h_blank;

--pomocne signaly pro pattern generator
x   <= H_counter;
y   <= V_counter;

clock_proc: process(clk)
begin

--citace H a V
if rising_edge(clk) then
    if reset = '1' then
        H_counter <= 0;
        V_counter <= 0;
    else

        if H_counter < H_TOTAL-1 then
            H_counter <= H_counter + 1;
        else
            H_counter <= 0;
            if V_counter < V_TOTAL-1 then
                V_counter <= V_counter + 1;
            else
                V_counter <= 0;
            end if;
        end if;

    end if;
end if;

end process;

--proces pro sync signaly
sync_proc: process(clk)
begin
if rising_edge(clk) then

    if reset = '1' then
        h_sync_sig <= '1';
        v_sync_sig <= '1';
    else
        if (H_counter >= H_SYNC_START) AND (H_counter < H_SYNC_END) then
            h_sync_sig <= '0'; --aktivni uroven
        else
            h_sync_sig <= '1';
        end if;

        if (V_counter >= V_SYNC_START) AND (V_counter < V_SYNC_END) then
            v_sync_sig <= '0'; --aktivni uroven
        else
            V_sync_sig <= '1';
        end if;
    end if;

end if;
end process;

--proces pro blank signaly
blank_proc: process(clk)
begin

if rising_edge(clk) then

    if reset =  '1' then
        h_blank <= '1';
        v_blank <= '1';
    else

        --H blank
        if H_counter >= H_VISIBLE then
            h_blank <= '1';
        else
            h_blank <= '0';
        end if;
        --V blank
        if V_counter >= V_VISIBLE then
            v_blank <= '1';
        else
            v_blank <= '0';
        end if;

    end if;
end if;

end process;

end architecture behavioral;
