--
-- Copyright (c) 1999-2000 University of California, Riverside.
-- Permission to copy is granted provided that this header remains
-- intact. This software is provided with no warranties.
--
-- Modified for PYNQ-Z2 AXI interface
--

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity CCDPP is

    generic (
        IMAGE_WIDTH   : positive := 128;
        SYSLEVEL_MODE : integer  := 1
    );

    port (
        rst         : in  STD_LOGIC;
        clk         : in  STD_LOGIC;

        -- Control
        start       : in  STD_LOGIC;
        clear       : in  STD_LOGIC;

        -- Input data
        wr_pixel    : in  STD_LOGIC;
        pixel_in    : in  STD_LOGIC_VECTOR(7 downto 0);

        -- Output data
        rd_pixel    : in  STD_LOGIC;
        pixel_out   : out STD_LOGIC_VECTOR(7 downto 0);

        -- Status
        busy        : out STD_LOGIC;
        done        : out STD_LOGIC;
        input_ready : out STD_LOGIC;
        error       : out STD_LOGIC
    );

end CCDPP;


architecture BHV of CCDPP is

    -- Store one row of image pixels
    type ROW_TYPE is array (0 to IMAGE_WIDTH-1)
        of UNSIGNED(7 downto 0);

    signal image : ROW_TYPE;

    -- State machine
    type STATE_TYPE is (
        ST_GETROW,
        ST_GETBIAS,
        ST_FIXBIAS,
        ST_OUTPUT
    );

    signal state : STATE_TYPE;

    -- Counters
    signal load_count : integer range 0 to IMAGE_WIDTH+2;
    signal col        : integer range 0 to IMAGE_WIDTH-1;

    -- Bias registers
    signal bias1 : UNSIGNED(7 downto 0);
    signal bias2 : UNSIGNED(7 downto 0);
    signal bias  : UNSIGNED(7 downto 0);

    signal error_reg : STD_LOGIC;

begin

    -- Status signals
    busy <= '1' when
        state = ST_GETBIAS or state = ST_FIXBIAS
        else '0';

    done <= '1' when state = ST_OUTPUT
        else '0';

    input_ready <= '1' when
        state = ST_GETROW and load_count < IMAGE_WIDTH+2
        else '0';

    error <= error_reg;

    -- Output current pixel
    pixel_out <= STD_LOGIC_VECTOR(image(col))
        when state = ST_OUTPUT
        else (others => '0');


    process(rst, clk)

        variable v8 : UNSIGNED(7 downto 0);
        variable v9 : SIGNED(8 downto 0);

    begin

        if rst = '1' then

            state      <= ST_GETROW;
            load_count <= 0;
            col        <= 0;

            bias1 <= (others => '0');
            bias2 <= (others => '0');
            bias  <= (others => '0');

            error_reg <= '0';

        elsif rising_edge(clk) then

            if clear = '1' then

                state      <= ST_GETROW;
                load_count <= 0;
                col        <= 0;

                bias1 <= (others => '0');
                bias2 <= (others => '0');
                bias  <= (others => '0');

                error_reg <= '0';

            else

                -- Check invalid interface operations
                if wr_pixel = '1' then
                    if state /= ST_GETROW or
                       load_count = IMAGE_WIDTH+2 then

                        error_reg <= '1';

                    end if;
                end if;

                if start = '1' then
                    if state /= ST_GETROW or
                       load_count /= IMAGE_WIDTH+2 then

                        error_reg <= '1';

                    end if;
                end if;

                if rd_pixel = '1' then
                    if state /= ST_OUTPUT then
                        error_reg <= '1';
                    end if;
                end if;


                case state is

                    ------------------------------------------
                    -- Receive image pixels and bias pixels
                    ------------------------------------------

                    when ST_GETROW =>

                        if wr_pixel = '1' and
                           load_count < IMAGE_WIDTH+2 then

                            if load_count < IMAGE_WIDTH then

                                image(load_count) <=
                                    UNSIGNED(pixel_in);

                            elsif load_count = IMAGE_WIDTH then

                                bias1 <= UNSIGNED(pixel_in);

                            elsif load_count = IMAGE_WIDTH+1 then

                                bias2 <= UNSIGNED(pixel_in);

                            end if;

                            load_count <= load_count + 1;

                        end if;

                        if start = '1' and
                           load_count = IMAGE_WIDTH+2 then

                            col   <= 0;
                            state <= ST_GETBIAS;

                        end if;


                    ------------------------------------------
                    -- Calculate average bias
                    ------------------------------------------

                    when ST_GETBIAS =>

                        if SYSLEVEL_MODE = 0 then

                            -- Original DESIGN_1 operation
                            v8 := bias1 + bias2;
                            bias <= shift_right(v8, 1);

                        else

                            -- SYSLEVEL signed operation
                            v9 := resize(SIGNED(bias1), 9)
                                + resize(SIGNED(bias2), 9);

                            -- Truncate signed division
                            -- toward zero, as in C
                            if v9(8) = '1' and v9(0) = '1' then

                                v9 := v9 + to_signed(1, 9);

                            end if;

                            bias <= UNSIGNED(
                                resize(shift_right(v9, 1), 8)
                            );

                        end if;

                        col   <= 0;
                        state <= ST_FIXBIAS;


                    ------------------------------------------
                    -- Correct image pixels
                    ------------------------------------------

                    when ST_FIXBIAS =>

                        if SYSLEVEL_MODE = 0 then

                            -- Original DESIGN_1 operation
                            image(col) <= image(col) + bias;

                        else

                            -- SYSLEVEL operation
                            image(col) <= image(col) - bias;

                        end if;

                        if col = IMAGE_WIDTH-1 then

                            col   <= 0;
                            state <= ST_OUTPUT;

                        else

                            col <= col + 1;

                        end if;


                    ------------------------------------------
                    -- Output corrected pixels
                    ------------------------------------------

                    when ST_OUTPUT =>

                        if rd_pixel = '1' then

                            if col = IMAGE_WIDTH-1 then

                                col        <= 0;
                                load_count <= 0;
                                state      <= ST_GETROW;

                            else

                                col <= col + 1;

                            end if;

                        end if;

                end case;

            end if;

        end if;

    end process;

end BHV;