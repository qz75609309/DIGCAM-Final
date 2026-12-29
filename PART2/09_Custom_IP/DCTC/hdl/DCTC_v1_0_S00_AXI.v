`timescale 1 ns / 1 ps

module DCTC_v1_0_S00_AXI #(

    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 4

)(

    input wire S_AXI_ACLK,
    input wire S_AXI_ARESETN,

    // AXI Write Address Channel
    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_AWADDR,
    input wire [2:0] S_AXI_AWPROT,
    input wire S_AXI_AWVALID,
    output wire S_AXI_AWREADY,

    // AXI Write Data Channel
    input wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_WDATA,
    input wire [(C_S_AXI_DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output wire S_AXI_WREADY,

    // AXI Write Response Channel
    output reg [1:0] S_AXI_BRESP,
    output reg S_AXI_BVALID,
    input wire S_AXI_BREADY,

    // AXI Read Address Channel
    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input wire [2:0] S_AXI_ARPROT,
    input wire S_AXI_ARVALID,
    output wire S_AXI_ARREADY,

    // AXI Read Data Channel
    output reg [C_S_AXI_DATA_WIDTH-1:0] S_AXI_RDATA,
    output reg [1:0] S_AXI_RRESP,
    output reg S_AXI_RVALID,
    input wire S_AXI_RREADY

);


    //--------------------------------------------------
    // Register address definition
    //--------------------------------------------------

    localparam ADDR_CONTROL  = 4'h0;
    localparam ADDR_STATUS   = 4'h4;
    localparam ADDR_DATA_IN  = 4'h8;
    localparam ADDR_DATA_OUT = 4'hC;


    //--------------------------------------------------
    // AXI write transaction storage
    //--------------------------------------------------

    reg [C_S_AXI_ADDR_WIDTH-1:0] aw_addr;

    reg [C_S_AXI_DATA_WIDTH-1:0] w_data;

    reg [(C_S_AXI_DATA_WIDTH/8)-1:0] w_strb;

    reg aw_pending;
    reg w_pending;

    wire write_fire;
    wire read_fire;


    assign S_AXI_AWREADY =
        S_AXI_ARESETN &&
        !aw_pending &&
        !S_AXI_BVALID;


    assign S_AXI_WREADY =
        S_AXI_ARESETN &&
        !w_pending &&
        !S_AXI_BVALID;


    assign write_fire =
        aw_pending &&
        w_pending &&
        !S_AXI_BVALID &&
        S_AXI_ARESETN;


    assign S_AXI_ARREADY =
        S_AXI_ARESETN &&
        !S_AXI_RVALID;


    assign read_fire =
        S_AXI_ARREADY &&
        S_AXI_ARVALID;


    //--------------------------------------------------
    // DCTC interface signals
    //--------------------------------------------------

    wire dctc_start;
    wire dctc_clear;

    wire dctc_wr_pixel;
    wire dctc_rd_coeff;

    wire [7:0] dctc_pixel_in;
    wire [15:0] dctc_coeff_out;

    wire dctc_busy;
    wire dctc_done;
    wire dctc_input_ready;
    wire dctc_error;


    //--------------------------------------------------
    // CONTROL register
    //--------------------------------------------------

    assign dctc_start =

        write_fire &&
        (aw_addr == ADDR_CONTROL) &&
        w_strb[0] &&
        w_data[0];


    assign dctc_clear =

        write_fire &&
        (aw_addr == ADDR_CONTROL) &&
        w_strb[0] &&
        w_data[1];


    //--------------------------------------------------
    // DATA_IN register
    //--------------------------------------------------

    assign dctc_wr_pixel =

        write_fire &&
        (aw_addr == ADDR_DATA_IN) &&
        w_strb[0];


    assign dctc_pixel_in = w_data[7:0];


    //--------------------------------------------------
    // DATA_OUT register
    //--------------------------------------------------

    assign dctc_rd_coeff =

        read_fire &&
        (S_AXI_ARADDR == ADDR_DATA_OUT);


    //--------------------------------------------------
    // AXI write handling
    //--------------------------------------------------

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            aw_addr <= 0;
            w_data  <= 0;
            w_strb  <= 0;

            aw_pending <= 1'b0;
            w_pending  <= 1'b0;

            S_AXI_BRESP  <= 2'b00;
            S_AXI_BVALID <= 1'b0;

        end else begin

            // Capture write address
            if (S_AXI_AWREADY &&
                S_AXI_AWVALID) begin

                aw_addr <= S_AXI_AWADDR;

                aw_pending <= 1'b1;

            end


            // Capture write data
            if (S_AXI_WREADY &&
                S_AXI_WVALID) begin

                w_data <= S_AXI_WDATA;
                w_strb <= S_AXI_WSTRB;

                w_pending <= 1'b1;

            end


            // Commit write transaction
            if (write_fire) begin

                aw_pending <= 1'b0;
                w_pending  <= 1'b0;

                S_AXI_BVALID <= 1'b1;


                case (aw_addr)

                    ADDR_CONTROL,
                    ADDR_DATA_IN:

                        S_AXI_BRESP <= 2'b00;

                    default:

                        S_AXI_BRESP <= 2'b10;

                endcase

            end else if (

                S_AXI_BVALID &&
                S_AXI_BREADY

            ) begin

                S_AXI_BVALID <= 1'b0;

            end

        end

    end


    //--------------------------------------------------
    // AXI read handling
    //--------------------------------------------------

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            S_AXI_RDATA  <= 0;
            S_AXI_RRESP  <= 2'b00;
            S_AXI_RVALID <= 1'b0;

        end else begin

            if (read_fire) begin

                S_AXI_RVALID <= 1'b1;
                S_AXI_RRESP  <= 2'b00;


                case (S_AXI_ARADDR)

                    //----------------------------------
                    // CONTROL
                    //----------------------------------

                    ADDR_CONTROL: begin

                        S_AXI_RDATA <= 0;

                    end


                    //----------------------------------
                    // STATUS
                    //
                    // bit 0: BUSY
                    // bit 1: DONE
                    // bit 2: INPUT_READY
                    // bit 3: ERROR
                    //----------------------------------

                    ADDR_STATUS: begin

                        S_AXI_RDATA <= {

                            {(C_S_AXI_DATA_WIDTH-4)
                              {1'b0}},

                            dctc_error,
                            dctc_input_ready,
                            dctc_done,
                            dctc_busy

                        };

                    end


                    //----------------------------------
                    // DATA_IN
                    //----------------------------------

                    ADDR_DATA_IN: begin

                        S_AXI_RDATA <= 0;

                    end


                    //----------------------------------
                    // DATA_OUT
                    // 16-bit signed DCT coefficient
                    //----------------------------------

                    ADDR_DATA_OUT: begin

                        S_AXI_RDATA <= {

                            {(C_S_AXI_DATA_WIDTH-16)
                              {1'b0}},

                            dctc_coeff_out

                        };

                    end


                    //----------------------------------
                    // Invalid address
                    //----------------------------------

                    default: begin

                        S_AXI_RDATA <= 0;
                        S_AXI_RRESP <= 2'b10;

                    end

                endcase

            end else if (

                S_AXI_RVALID &&
                S_AXI_RREADY

            ) begin

                S_AXI_RVALID <= 1'b0;

            end

        end

    end


    //--------------------------------------------------
    // Instantiate DCTC VHDL hardware module
    //--------------------------------------------------

    DCTC u_dctc (

        .clk         (S_AXI_ACLK),
        .rst         (~S_AXI_ARESETN),

        .start       (dctc_start),
        .clear       (dctc_clear),

        .wr_pixel    (dctc_wr_pixel),
        .pixel_in    (dctc_pixel_in),

        .rd_coeff    (dctc_rd_coeff),
        .coeff_out   (dctc_coeff_out),

        .busy        (dctc_busy),
        .done        (dctc_done),
        .input_ready (dctc_input_ready),
        .error       (dctc_error)

    );


endmodule