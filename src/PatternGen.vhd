library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- bude generovat obraz

entity PatternGen is
generic(
x_size : positive := 80;
y_size : positive := 80
);
port(
    clk             :   in std_logic;
    tlacitko        :   in std_logic;
    x               :   in integer range 0 to 800;
    y               :   in integer range 0 to 525;
    data            :   out std_logic_vector(23 downto 0)
);
end entity PatternGen;

architecture behavioral of PatternGen is

    signal x_condition : std_logic := '0';
    signal y_condition : std_logic := '0';

    signal Red          : std_logic_vector(7 downto 0) := (others => '0');
    signal Green        : std_logic_vector(7 downto 0) := (others => '0');
    signal Blue         : std_logic_vector(7 downto 0) := (others => '0');

    signal Red_buff_1          : std_logic_vector(7 downto 0) := (others => '0');
    signal Green_buff_1        : std_logic_vector(7 downto 0) := (others => '0');
    signal Blue_buff_1         : std_logic_vector(7 downto 0) := (others => '0');

    signal Red_buff_2          : std_logic_vector(7 downto 0) := (others => '0');
    signal Green_buff_2        : std_logic_vector(7 downto 0) := (others => '0');
    signal Blue_buff_2         : std_logic_vector(7 downto 0) := (others => '0');

    signal BlackCounter : integer range 0 to 80 := 0;
    signal WhiteCounter : integer range 0 to 80 := 0;
    signal VerticalCounter  : integer range 0 to 80 := 0;

    signal flipBoard    :   std_logic := '0';

    type rectangle is (White, Black);
    signal currentRectangle : rectangle := White; 

begin

--Draw a Chessboard

--detekce zda jsme v obdelniku kde vykreslujeme
x_condition <= '1' when x > 200 AND x < 400 else
               '0';

y_condition <= '1' when y > 200 AND y < 300 else
               '0';
--vystupni data
data <= Red & Green & Blue;

--tvorba obdelniku
data_proc: process(clk)
begin

if rising_edge(clk) then
    --kontrola zda jsme uvnitr generovaneho obrazu
    if x < 640 AND y < 480 then

        if x = 0 then
            --currentRectangle <= Black;
            WhiteCounter <= 0;
            BlackCounter <= 0;
            --kontrola vertikalniho posuvu
            if VerticalCounter < y_size-1 then
                VerticalCounter <= VerticalCounter + 1;
            else
                VerticalCounter <= 0;
                --flipBoard
                if flipBoard = '0' then    
                    currentRectangle <= Black;
                    flipBoard <= '1';
                else
                    currentRectangle <= White;
                    flipBoard <= '0';
                end if;
            end if;
        end if;
        --vykreslovani sachovnice
        case currentRectangle is
            when White =>
                if WhiteCounter < x_size-1 then
                    WhiteCounter <= WhiteCounter + 1;
                else
                    WhiteCounter <= 0;
                    currentRectangle <= Black;
                end if;
            if tlacitko = '1' then
                Red_buff_1     <= X"FF";
                Green_buff_1   <= X"FF";
                Blue_buff_1    <= X"FF";
            else
                Red_buff_1     <= X"00";
                Green_buff_1   <= X"00";
                Blue_buff_1    <= X"00";

            end if;

            when Black =>
                 if BlackCounter < x_size-1 then
                    BlackCounter <= BlackCounter + 1;
                else
                    BlackCounter <= 0;
                    currentRectangle <= White;
                end if; 

           if tlacitko = '0' then
                Red_buff_1     <= X"FF";
                Green_buff_1   <= X"FF";
                Blue_buff_1    <= X"FF";
            else
                Red_buff_1     <= X"00";
                Green_buff_1   <= X"00";
                Blue_buff_1    <= X"00";

            end if;
        end case;
    else
        Red_buff_1     <= X"00";
        Green_buff_1   <= X"00";
        Blue_buff_1    <= X"00";
    end if;

        --bufferovani
        Red_buff_2      <= Red_buff_1;
        Green_buff_2    <= Green_buff_1;
        Blue_buff_2     <= Blue_buff_1;
        


 --   if x_condition = '1' AND y_condition = '1' then
 --       Red     <= X"FF";
 --       Green   <= X"00";
 --       Blue    <= X"00";
 --   else
 --       Red     <= X"00";
 --       Green   <= X"00";
 --       Blue    <= X"00";
 --   end if;
end if;
end process;

Red     <= Red_buff_2;
Green   <= Green_buff_2;
Blue    <= Blue_buff_2;


end architecture behavioral;