--Copyright (C)2014-2023 Gowin Semiconductor Corporation.
--All rights reserved.
--File Title: Template file for instantiation
--GOWIN Version: V1.9.9 Beta-4 Education
--Part Number: GW1NR-LV9QN88PC6/I5
--Device: GW1NR-9
--Device Version: C
--Created Time: Wed May 20 07:24:18 2026

--Change the instance name and port connections to the signal names
----------Copy here to design--------

component Gowin_rPLL_250
    port (
        clkout: out std_logic;
        clkin: in std_logic
    );
end component;

your_instance_name: Gowin_rPLL_250
    port map (
        clkout => clkout_o,
        clkin => clkin_i
    );

----------Copy end-------------------
