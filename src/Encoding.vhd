library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--spocita jednicky v data_in
--udela XOR nebo XNOR na datech dle poctu jednicek
--pote nasleduje inverze bitu

entity EncodingUnit is
port(
    clk         : in    std_logic;
    h_sync      : in    std_logic;
    v_sync      : in    std_logic;
    video_active: in    std_logic;
    reset       : in    std_logic;
    data_in     : in    std_logic_vector(7 downto 0);
    data_out    : out   std_logic_vector(9 downto 0)
);
end entity EncodingUnit;

architecture behavioral of EncodingUnit is

    --pocty jednicek
    signal ones         : unsigned(3 downto 0) := (others => '0');
    signal data_in_sig  : std_logic_vector(7 downto 0) := (others => '0');
    signal data_out_sig : std_logic_vector(9 downto 0) := (others => '0');

    signal Stage_1_vector : std_logic_vector(8 downto 0) := (others => '0');
    signal Stage_2_vector : std_logic_vector(9 downto 0) := (others => '0');

    signal ones_in_stage_1 : unsigned(3 downto 0) := (others => '0');

    signal case_select      : std_logic_vector(1 downto 0) := (others => '0');

    --akumulator disaprity, sleduje pocet 1 a 0, pozitivni hodnota - vice jednicek
    signal disparity    : signed(4 downto 0)            := (others => '0');

    signal buff_1       :std_logic_vector(9 downto 0) := (others => '0');
    signal buff_2       :std_logic_vector(9 downto 0) := (others => '0');

    type t_ctrl_symbols is array(0 to 3) of std_logic_vector(9 downto 0);
    constant CTRL_SYMBOLS : t_ctrl_symbols := (
        0 => "1101010100", --sync signaly neaktivni
        1 => "0010101011", --h sync active
        2 => "0101010100", --v sync active
        3 => "1010101011"  --h_sync + v_sync active
    );  

begin

--cteni a zapis z portu
data_in_sig     <= data_in;
data_out        <= buff_2;


--proces enkodovani
--Stage_1: process(data_in_sig)
Stage_1: process(clk)
variable count : unsigned(3 downto 0);
variable data_stage_1 : std_logic_vector(8 downto 0);
begin
if rising_edge(clk) then
    -- vynuluj count
    count := (others => '0');
    -- secti jednicky
    for i in 0 to 7 loop
        if data_in_sig(i) = '1' then
            count := count + 1;
        end if;
    end loop;

    ones <= count;

    -- Minimalizace tranzici
    if ones >= 4 OR (data_in_sig(0) = '0' AND ones = 4) then --funkce XNOR
        data_stage_1(0) := data_in_sig(0);
        data_stage_1(1) := data_in_sig(1) XNOR data_stage_1(0);
        data_stage_1(2) := data_in_sig(2) XNOR data_stage_1(1);
        data_stage_1(3) := data_in_sig(3) XNOR data_stage_1(2);
        data_stage_1(4) := data_in_sig(4) XNOR data_stage_1(3);
        data_stage_1(5) := data_in_sig(5) XNOR data_stage_1(4);
        data_stage_1(6) := data_in_sig(6) XNOR data_stage_1(5);
        data_stage_1(7) := data_in_sig(7) XNOR data_stage_1(6);
        --kodovaci bit
        data_stage_1(8) := '0';
    else -- funkce XOR
        data_stage_1(0) := data_in_sig(0);
        data_stage_1(1) := data_in_sig(1) XOR data_stage_1(0);
        data_stage_1(2) := data_in_sig(2) XOR data_stage_1(1);
        data_stage_1(3) := data_in_sig(3) XOR data_stage_1(2);
        data_stage_1(4) := data_in_sig(4) XOR data_stage_1(3);
        data_stage_1(5) := data_in_sig(5) XOR data_stage_1(4);
        data_stage_1(6) := data_in_sig(6) XOR data_stage_1(5);
        data_stage_1(7) := data_in_sig(7) XOR data_stage_1(6);
        --kodovaci bit
        data_stage_1(8) := '1';
    end if;
    --vystup Stage 1
    Stage_1_vector <= data_stage_1;   
end if; 
end process;

--secti jendicky v stage 1
Stage_1_count:process(Stage_1_vector)
variable count : unsigned(3 downto 0);
begin
count := (others => '0');
for i in 0 to 7 loop
    if Stage_1_vector(i) = '1' then
        count := count + 1;
    end if;
end loop;
ones_in_stage_1 <= count;
end process;

case_select <= v_sync & h_sync;

--DC balance
Stage_2: process(clk)
variable zero_count : signed(4 downto 0);
variable ones_count : signed(4 downto 0);
variable difference : signed(4 downto 0);
variable data_stage_2 : std_logic_vector(8 downto 0);
begin

if rising_edge(clk) then
    if reset = '1' then
        disparity <= (others => '0');
        Stage_2_vector <= (others => '0');
    elsif video_active = '0' then

        disparity <= (others => '0');
        --vyber kontrolnich signalu, kdyz je neaktivni video signal
        case case_select is
            when "00"   => Stage_2_vector <= CTRL_SYMBOLS(0);
            when "01"   => Stage_2_vector <= CTRL_SYMBOLS(1);
            when "10"   => Stage_2_vector <= CTRL_SYMBOLS(2);
            when OTHERS => Stage_2_vector <= CTRL_SYMBOLS(3);
        end case;

    else
        ones_count := signed(resize(ones_in_stage_1, 5));
        zero_count := to_signed(8,5) - ones_count;
        difference := ones_count - zero_count;

        if disparity = 0 or ones_in_stage_1 = 4 then
            --vyrovnany pocet jednicek a nul
            Stage_2_vector(9)             <= NOT Stage_1_vector(8);
            Stage_2_vector(8)             <= Stage_1_vector(8);

            if Stage_1_vector(8) = '1' then
                Stage_2_vector(7 downto 0)    <= Stage_1_vector(7 downto 0);
            else
                Stage_2_vector(7 downto 0)    <= NOT Stage_1_vector(7 downto 0);
            end if;
            --Stage_2_vector(7 downto 0)    <= Stage_1_vector(7 downto 0); --toto upravit
        
            --update disparity
            if Stage_1_vector(8) = '0' then
                disparity <= disparity - difference;
            else    
                disparity <= disparity + difference;
            end if;
        --nevyrovnany pocet jednicek a nul
        elsif (disparity > 0 AND ones_in_stage_1 > 4) OR (disparity < 0 AND ones_in_stage_1 < 4) then
            Stage_2_vector(9)             <= '1';
            Stage_2_vector(8)             <= Stage_1_vector(8);
            Stage_2_vector(7 downto 0)    <= NOT Stage_1_vector(7 downto 0);

            --update disparity
            if Stage_1_vector(8) = '1' then
                disparity <= disparity + to_signed(2,5) - difference;
            else
                disparity <= disparity - difference;
            end if;
        --zadne zmeny
        else
            Stage_2_vector(9)             <= '0';
            Stage_2_vector(8)             <= Stage_1_vector(8);
            Stage_2_vector(7 downto 0)    <= Stage_1_vector(7 downto 0);

            -- update disparity
            if Stage_1_vector(8) = '1' then
                disparity <= disparity + difference;
            else
                disparity <= disparity - to_signed(2, 5) + difference;
            end if;
        end if;

    end if;

    buff_1 <= Stage_2_vector;
    buff_2 <= buff_1;

end if;

end process;

end architecture behavioral;