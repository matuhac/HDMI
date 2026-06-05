library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Top is
port(
    clk         :   in  std_logic;
    tlacitko    :   in  std_logic;
    led         :   out   std_logic;
    tmds_p      :   out std_logic_vector(2 downto 0);
    tmds_n      :   out std_logic_vector(2 downto 0);
    tmds_clk_p      :   out std_logic;
    tmds_clk_n      :   out std_logic
);
end entity Top;

architecture behavioral of Top is

    signal x_sig                : integer range 0 to 800 := 0;
    signal y_sig                : integer range 0 to 525 := 0;

    signal video_valid_sig      : std_logic := '0';

    signal hsync_sig            : std_logic := '0';
    signal vsync_sig            : std_logic := '0';

    signal image_data           : std_logic_vector(23 downto 0) := (others => '0');
    signal processed_image_data : std_logic_vector(29 downto 0) := (others => '0');

    signal pixel_clock_25MHz_raw    : std_logic := '0';
    signal pixel_clock_25MHz        : std_logic := '0';
    signal pixel_clock_5x_raw       : std_logic := '0';
    signal pixel_clock_5x           : std_logic := '0';

    signal RedSerialized        :   std_logic := '0';
    signal GreenSerialized      :   std_logic := '0';
    signal BlueSerialized       :   std_logic := '0';

    --vystupni signaly
    signal tmds_p_sig           :   std_logic_vector(2 downto 0) := (others => '0');
    signal tmds_n_sig           :   std_logic_vector(2 downto 0) := (others => '0');
    signal tmds_clk_p_sig       :   std_logic := '0';
    signal tmds_clk_n_sig       :   std_logic := '0';

    signal lock_sig             : std_logic := '0';
    signal inv_lock_sig         : std_logic := '0';

    --signaly pro pamet
    --Data
    signal Data_IN_A              :std_logic_vector(23 downto 0) := (others => '0');
    signal Data_IN_B              :std_logic_vector(23 downto 0) := (others => '0');
    signal Data_OUT_A             :std_logic_vector(23 downto 0) := (others => '0');
    signal Data_OUT_B             :std_logic_vector(23 downto 0) := (others => '0');
    --adresy
    signal Adress_A               :unsigned(23 downto 0) := (others => '0');
    signal Adress_B               :unsigned(23 downto 0) := (others => '0');
    --write/read
    signal WREA                 : std_logic := '0';
    signal WREB                 : std_logic := '0';
    --clock enable
    signal CEA                 : std_logic := '0';
    signal CEB                 : std_logic := '0';

    signal BRAM_CLK             : std_logic := '0';

    component OSER10
        generic (
            GSREN : string := "false";  -- Global set/reset enable
            LSREN : string := "true"    -- Local  set/reset enable
        );
        port (
            Q     : out std_logic;      -- Serial output -> ELVDS_OBUF input
            D0    : in  std_logic;      -- Parallel input bit 0  (first out)
            D1    : in  std_logic;
            D2    : in  std_logic;
            D3    : in  std_logic;
            D4    : in  std_logic;
            D5    : in  std_logic;
            D6    : in  std_logic;
            D7    : in  std_logic;
            D8    : in  std_logic;
            D9    : in  std_logic;      -- Parallel input bit 9  (last out)
            FCLK  : in  std_logic;      -- Fast (serial) clock  — 10x pixel
            PCLK  : in  std_logic;      -- Parallel (pixel) clock
            RESET : in  std_logic       -- Active-high reset
        );
    end component;

    component BUFG
    port(
        I   : in  std_logic;
        O   : out std_logic
    );
    end component;

    component ELVDS_OBUF
        port (
            I  : in  std_logic;    -- Single-ended serial input
            O  : out std_logic;    -- Positive differential output  (+)
            OB : out std_logic     -- Negative differential output  (-), inverted
        );
    end component;

    component Gowin_CLKDIV
        port (
            clkout: out std_logic;
            hclkin: in std_logic;
            resetn: in std_logic;
            calib: in std_logic
        );
    end component;



begin

inv_lock_sig <= NOT lock_sig;
--inv_lock_sig <= lock_sig;

--debug
led <= NOT lock_sig;

enkodovani_red: entity work.EncodingUnit
port map(
    clk         => pixel_clock_25MHz,
    h_sync      => hsync_sig,
    v_sync      => vsync_sig,
    video_active=> video_valid_sig,
    reset       => inv_lock_sig,
    data_in     => Data_OUT_B(23 downto 16), --image_data(23 downto 16),
    data_out    => processed_image_data(29 downto 20)
); 

enkodovani_green: entity work.EncodingUnit
port map(
    clk         => pixel_clock_25MHz,
    h_sync      => hsync_sig,
    v_sync      => vsync_sig,
    video_active=> video_valid_sig,
    reset       => inv_lock_sig,
    data_in     => Data_OUT_B(15 downto 8), --image_data(15 downto 8),
    data_out    => processed_image_data(19 downto 10)
);

enkodovani_blue: entity work.EncodingUnit
port map(
    clk         => pixel_clock_25MHz,
    h_sync      => hsync_sig,
    v_sync      => vsync_sig,
    video_active=> video_valid_sig,
    reset       => inv_lock_sig,
    data_in     => Data_OUT_B(7 downto 0), --image_data(7 downto 0),
    data_out    => processed_image_data(9 downto 0)
);

VidGen: entity work.VidTimGen
port map(
    clk         => pixel_clock_25MHz,
    reset       => inv_lock_sig,
    h_sync      => hsync_sig,
    v_sync      => vsync_sig,
    x           => x_sig,
    y           => y_sig,
    video_valid => video_valid_sig
);

Pattern: entity work.PatternGen
port map(
    clk         => pixel_clock_25MHz,
    tlacitko    => tlacitko,
    x           => x_sig,
    y           => y_sig,
    data        => image_data
);

--PLL jednotky
--250 MHz
PLL_250MHz: entity work.rPLL_unit
    port map (
        clkout  => pixel_clock_5x_raw,
        lock    => lock_sig,
        clkoutd => OPEN, --pixel_clock_25MHz_raw,
        clkin   => clk
    );

CLKDIVIDER: Gowin_CLKDIV
    port map (
        clkout => pixel_clock_25MHz_raw,
        hclkin => pixel_clock_5x,
        resetn => lock_sig,
        calib => '1'
    );

--bufferovani clock signalu
bufg_clock_1: BUFG
port map( 
    I => pixel_clock_5x_raw,
    O => pixel_clock_5x
);

bufg_clock_2: BUFG
port map( 
    I => pixel_clock_25MHz_raw,
    O => pixel_clock_25MHz
);



-------------------------------------
--BRAM-------------------------------
-------------------------------------
BRAM_Pamet: Entity work.Gowin_DPB
    port map (
        douta   => Data_OUT_A,
        doutb   => Data_OUT_B,
        clka    => BRAM_CLK,
        ocea    => '0',
        cea     => CEA,
        reseta  => '0',
        wrea    => WREA,
        clkb    => BRAM_CLK,
        oceb    => '0',
        ceb     => CEB,
        resetb  => '0',
        wreb    => WREB,
        ada     => std_logic_vector(Adress_A),
        dina    => Data_IN_A,
        adb     => std_logic_vector(Adress_B),
        dinb    => Data_IN_B
    );
--povoleni hodin
CEA <= '1';
CEB <= '1';

BRAM_CLK <= NOT pixel_clock_25MHz;

--R/W
WREA <= '1'; --zapis
WREB <= '0'; --cteni

DATA_IN_A <= image_data;
Data_IN_B <= (others => '0');

--Adresy
addr_proc:process(BRAM_CLK)
begin
if falling_edge(BRAM_CLK) then
    if Adress_A < 307200 then
        Adress_A <= Adress_A + 1;
    else
        Adress_A <= (others => '0');
    end if;
end if;
end process;

Adress_B <= Adress_A;

--SERDES
Red_Serializer: OSER10
generic map(
    GSREN => "false",
    LSREN => "true"
)
port map(
    Q       => RedSerialized,
    D0      => processed_image_data(0),
    D1      => processed_image_data(1),
    D2      => processed_image_data(2),
    D3      => processed_image_data(3),
    D4      => processed_image_data(4),
    D5      => processed_image_data(5),
    D6      => processed_image_data(6),
    D7      => processed_image_data(7),
    D8      => processed_image_data(8),
    D9      => processed_image_data(9),
    FCLK    => pixel_clock_5x,
    PCLK    => pixel_clock_25MHz,
    RESET   => inv_lock_sig
);

Green_Serializer: OSER10
generic map(
    GSREN => "false",
    LSREN => "true"
)
port map(
    Q       => greenSerialized,
    D0      => processed_image_data(10),
    D1      => processed_image_data(11),
    D2      => processed_image_data(12),
    D3      => processed_image_data(13),
    D4      => processed_image_data(14),
    D5      => processed_image_data(15),
    D6      => processed_image_data(16),
    D7      => processed_image_data(17),
    D8      => processed_image_data(18),
    D9      => processed_image_data(19),
    FCLK    => pixel_clock_5x,
    PCLK    => pixel_clock_25MHz,
    RESET   => inv_lock_sig
);

Blue_Serializer: OSER10
generic map(
    GSREN => "false",
    LSREN => "true"
)
port map(
    Q       => BlueSerialized,
    D0      => processed_image_data(20),
    D1      => processed_image_data(21),
    D2      => processed_image_data(22),
    D3      => processed_image_data(23),
    D4      => processed_image_data(24),
    D5      => processed_image_data(25),
    D6      => processed_image_data(26),
    D7      => processed_image_data(27),
    D8      => processed_image_data(28),
    D9      => processed_image_data(29),
    FCLK    => pixel_clock_5x,
    PCLK    => pixel_clock_25MHz,
    RESET   => inv_lock_sig
);

--LVDS
Red_LVDS: ELVDS_OBUF
port map(
    O   =>  tmds_p(0),
    OB  =>  tmds_n(0),
    I   => RedSerialized
);
Green_LVDS: ELVDS_OBUF
port map(
    O   =>  tmds_p(1),
    OB  =>  tmds_n(1),
    I   => GreenSerialized
);
Blue_LVDS: ELVDS_OBUF
port map(
    O   =>  tmds_p(2),
    OB  =>  tmds_n(2),
    I   => BlueSerialized
);
--clock buffer
Clock_LVDS: ELVDS_OBUF
port map(
    O   =>  tmds_clk_p,
    OB  =>  tmds_clk_n,
    I   => pixel_clock_25MHz
);


end architecture behavioral;