--
-- Copyright (c) 1999-2000 University of California, Riverside.
-- Permission to copy is granted provided that this header remains
-- intact. This software is provided with no warranties.
--
-- Modified for PYNQ-Z2 AXI interface
-- Q6 fixed-point DCT
--

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity DCTC is

    port (
        clk         : in  STD_LOGIC;
        rst         : in  STD_LOGIC;

        -- Control
        start       : in  STD_LOGIC;
        clear       : in  STD_LOGIC;

        -- Input pixel
        wr_pixel    : in  STD_LOGIC;
        pixel_in    : in  STD_LOGIC_VECTOR(7 downto 0);

        -- Output DCT coefficient
        rd_coeff    : in  STD_LOGIC;
        coeff_out   : out STD_LOGIC_VECTOR(15 downto 0);

        -- Status
        busy        : out STD_LOGIC;
        done        : out STD_LOGIC;
        input_ready : out STD_LOGIC;
        error       : out STD_LOGIC
    );

end DCTC;


architecture BHV of DCTC is

    --------------------------------------------------
    -- Q6 cosine lookup table
    --------------------------------------------------

    type COS_ROW_TYPE is
        array (0 to 7) of integer range -64 to 64;

    type COS_TABLE_TYPE is
        array (0 to 7) of COS_ROW_TYPE;

    constant COS_TABLE : COS_TABLE_TYPE := (

        (64, 62, 59, 53, 45, 35, 24, 12),
        (64, 53, 24,-12,-45,-62,-59,-35),
        (64, 35,-24,-62,-45, 12, 59, 53),
        (64, 12,-59,-35, 45, 53,-24,-62),
        (64,-12,-59, 35, 45,-53,-24, 62),
        (64,-35,-24, 62,-45,-12, 59,-53),
        (64,-53, 24, 12,-45, 62,-59, 35),
        (64,-62, 59,-53, 45,-35, 24,-12)

    );

    constant Q_BITS  : integer := 6;
    constant Q_SCALE : integer := 64;

    constant ONE_OVER_SQRT_TWO : integer := 45;


    --------------------------------------------------
    -- Internal buffers
    --------------------------------------------------

    type INPUT_TYPE is array (0 to 63)
        of SIGNED(7 downto 0);

    type TEMP_TYPE is array (0 to 63)
        of integer range -65536 to 65536;

    type OUTPUT_TYPE is array (0 to 63)
        of SIGNED(15 downto 0);

    signal input_buffer  : INPUT_TYPE;
    signal temp_buffer   : TEMP_TYPE;
    signal output_buffer : OUTPUT_TYPE;


    --------------------------------------------------
    -- State machine
    --------------------------------------------------

    type STATE_TYPE is (

        ST_INPUT,
        ST_FIRST_PASS,
        ST_SECOND_PASS,
        ST_NORM_1,
        ST_NORM_2,
        ST_NORM_3,
        ST_STORE,
        ST_OUTPUT

    );

    signal state : STATE_TYPE;


    --------------------------------------------------
    -- Counters and accumulator
    --------------------------------------------------

    signal load_count : integer range 0 to 64;

    signal read_index : integer range 0 to 63;

    signal row_idx : integer range 0 to 7;
    signal col_idx : integer range 0 to 7;
    signal k_idx   : integer range 0 to 7;

    subtype ACC_TYPE is
        integer range -1048576 to 1048575;

    signal acc : ACC_TYPE;

    signal error_reg : STD_LOGIC;


    --------------------------------------------------
    -- Q6 multiplication
    -- Arithmetic right shift, matching ARM GCC
    --------------------------------------------------

    function qmul(a : integer;
                  b : integer)
                  return integer is

        variable product : SIGNED(28 downto 0);

    begin

        product := to_signed(a, 21)
                 * to_signed(b, 8);

        return to_integer(
            shift_right(product, Q_BITS)
        );

    end function;


begin

    --------------------------------------------------
    -- Status signals
    --------------------------------------------------

    busy <= '1' when
        state /= ST_INPUT and
        state /= ST_OUTPUT
        else '0';

    done <= '1' when
        state = ST_OUTPUT
        else '0';

    input_ready <= '1' when
        state = ST_INPUT and
        load_count < 64
        else '0';

    error <= error_reg;


    --------------------------------------------------
    -- Current output coefficient
    --------------------------------------------------

    coeff_out <= STD_LOGIC_VECTOR(
        output_buffer(read_index)
    ) when state = ST_OUTPUT
      else (others => '0');


    --------------------------------------------------
    -- Main process
    --------------------------------------------------

    process(clk, rst)

        variable next_sum : ACC_TYPE;

    begin

        if rst = '1' then

            state      <= ST_INPUT;
            load_count <= 0;
            read_index <= 0;

            row_idx <= 0;
            col_idx <= 0;
            k_idx   <= 0;

            acc <= 0;

            error_reg <= '0';

        elsif rising_edge(clk) then

            if clear = '1' then

                state      <= ST_INPUT;
                load_count <= 0;
                read_index <= 0;

                row_idx <= 0;
                col_idx <= 0;
                k_idx   <= 0;

                acc <= 0;

                error_reg <= '0';

            else

                --------------------------------------
                -- Check invalid interface operations
                --------------------------------------

                if wr_pixel = '1' then

                    if state /= ST_INPUT or
                       load_count = 64 then

                        error_reg <= '1';

                    end if;

                end if;


                if start = '1' then

                    if state /= ST_INPUT or
                       load_count /= 64 then

                        error_reg <= '1';

                    end if;

                end if;


                if rd_coeff = '1' then

                    if state /= ST_OUTPUT then

                        error_reg <= '1';

                    end if;

                end if;


                case state is

                    ----------------------------------
                    -- Receive 64 input pixels
                    ----------------------------------

                    when ST_INPUT =>

                        if wr_pixel = '1' and
                           load_count < 64 then

                            input_buffer(load_count)
                                <= SIGNED(pixel_in);

                            load_count <= load_count + 1;

                        end if;


                        if start = '1' and
                           load_count = 64 then

                            row_idx <= 0;
                            col_idx <= 0;
                            k_idx   <= 0;

                            acc <= 0;

                            state <= ST_FIRST_PASS;

                        end if;


                    ----------------------------------
                    -- First DCT pass
                    -- s(x,v) = sum(pixel * cosine)
                    --
                    -- This is equivalent to
                    -- qmul(pixel * 64, cosine)
                    ----------------------------------

                    when ST_FIRST_PASS =>

                        next_sum := acc +

                            to_integer(
                                input_buffer(
                                    row_idx * 8 + k_idx
                                )
                            )

                            * COS_TABLE(k_idx)(col_idx);


                        if k_idx = 7 then

                            temp_buffer(
                                row_idx * 8 + col_idx
                            ) <= next_sum;

                            k_idx <= 0;
                            acc   <= 0;

                            if col_idx = 7 then

                                col_idx <= 0;

                                if row_idx = 7 then

                                    row_idx <= 0;

                                    state <= ST_SECOND_PASS;

                                else

                                    row_idx <= row_idx + 1;

                                end if;

                            else

                                col_idx <= col_idx + 1;

                            end if;

                        else

                            acc <= next_sum;

                            k_idx <= k_idx + 1;

                        end if;


                    ----------------------------------
                    -- Second DCT pass
                    -- r = sum(qmul(s(x,v), cosine))
                    ----------------------------------

                    when ST_SECOND_PASS =>

                        next_sum := acc +

                            qmul(

                                temp_buffer(
                                    k_idx * 8 + col_idx
                                ),

                                COS_TABLE(k_idx)(row_idx)

                            );


                        if k_idx = 7 then

                            acc <= next_sum;

                            k_idx <= 0;

                            state <= ST_NORM_1;

                        else

                            acc <= next_sum;

                            k_idx <= k_idx + 1;

                        end if;


                    ----------------------------------
                    -- Multiply by 0.25 in Q6
                    ----------------------------------

                    when ST_NORM_1 =>

                        acc <= qmul(acc, 16);

                        state <= ST_NORM_2;


                    ----------------------------------
                    -- C(u)
                    ----------------------------------

                    when ST_NORM_2 =>

                        if row_idx = 0 then

                            acc <= qmul(
                                acc,
                                ONE_OVER_SQRT_TWO
                            );

                        end if;

                        state <= ST_NORM_3;


                    ----------------------------------
                    -- C(v)
                    ----------------------------------

                    when ST_NORM_3 =>

                        if col_idx = 0 then

                            acc <= qmul(
                                acc,
                                ONE_OVER_SQRT_TWO
                            );

                        end if;

                        state <= ST_STORE;


                    ----------------------------------
                    -- Convert Q6 result to integer
                    ----------------------------------

                    when ST_STORE =>

                        output_buffer(
                            row_idx * 8 + col_idx
                        ) <= to_signed(

                            acc / Q_SCALE,

                            16
                        );

                        acc   <= 0;
                        k_idx <= 0;

                        if col_idx = 7 then

                            col_idx <= 0;

                            if row_idx = 7 then

                                row_idx <= 0;

                                read_index <= 0;

                                state <= ST_OUTPUT;

                            else

                                row_idx <= row_idx + 1;

                                state <= ST_SECOND_PASS;

                            end if;

                        else

                            col_idx <= col_idx + 1;

                            state <= ST_SECOND_PASS;

                        end if;


                    ----------------------------------
                    -- Output 64 DCT coefficients
                    ----------------------------------

                    when ST_OUTPUT =>

                        if rd_coeff = '1' then

                            if read_index = 63 then

                                read_index <= 0;
                                load_count <= 0;

                                state <= ST_INPUT;

                            else

                                read_index <=
                                    read_index + 1;

                            end if;

                        end if;

                end case;

            end if;

        end if;

    end process;

end BHV;