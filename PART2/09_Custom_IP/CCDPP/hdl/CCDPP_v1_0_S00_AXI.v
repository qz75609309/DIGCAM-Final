`timescale 1 ns / 1 ps

module CCDPP_v1_0_S00_AXI #(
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
        S_AXI_ARESETN && !aw_pending && !S_AXI_BVALID;

    assign S_AXI_WREADY =
        S_AXI_ARESETN && !w_pending && !S_AXI_BVALID;

    assign write_fire =
        aw_pending && w_pending && !S_AXI_BVALID
        && S_AXI_ARESETN;

    assign S_AXI_ARREADY =
        S_AXI_ARESETN && !S_AXI_RVALID;

    assign read_fire =
        S_AXI_ARREADY && S_AXI_ARVALID;


    //--------------------------------------------------
    // CCDPP interface signals
    //--------------------------------------------------

    wire ccdpp_start;
    wire ccdpp_clear;
    wire ccdpp_wr_pixel;
    wire ccdpp_rd_pixel;

    wire [7:0] ccdpp_pixel_in;
    wire [7:0] ccdpp_pixel_out;

    wire ccdpp_busy;
    wire ccdpp_done;
    wire ccdpp_input_ready;
    wire ccdpp_error;


    //--------------------------------------------------
    // CONTROL register
    //--------------------------------------------------

    assign ccdpp_start =
        write_fire &&
        (aw_addr == ADDR_CONTROL) &&
        w_strb[0] &&
        w_data[0];

    assign ccdpp_clear =
        write_fire &&
        (aw_addr == ADDR_CONTROL) &&
        w_strb[0] &&
        w_data[1];


    //--------------------------------------------------
    // DATA_IN register
    //--------------------------------------------------

    assign ccdpp_wr_pixel =
        write_fire &&
        (aw_addr == ADDR_DATA_IN) &&
        w_strb[0];

    assign ccdpp_pixel_in = w_data[7:0];


    //--------------------------------------------------
    // DATA_OUT register
    //--------------------------------------------------

    assign ccdpp_rd_pixel =
        read_fire &&
        (S_AXI_ARADDR == ADDR_DATA_OUT);


    //--------------------------------------------------
    // AXI write handling
    //--------------------------------------------------

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            aw_addr     <= 0;
            w_data      <= 0;
            w_strb      <= 0;

            aw_pending  <= 1'b0;
            w_pending   <= 1'b0;

            S_AXI_BRESP  <= 2'b00;
            S_AXI_BVALID <= 1'b0;

        end else begin

            // Capture write address
            if (S_AXI_AWREADY && S_AXI_AWVALID) begin

                aw_addr    <= S_AXI_AWADDR;
                aw_pending <= 1'b1;

            end

            // Capture write data
            if (S_AXI_WREADY && S_AXI_WVALID) begin

                w_data    <= S_AXI_WDATA;
                w_strb    <= S_AXI_WSTRB;

                w_pending <= 1'b1;

            end

            // Commit one complete write transaction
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

            end else if (S_AXI_BVALID &&
                         S_AXI_BREADY) begin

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

                    // CONTROL
                    ADDR_CONTROL: begin

                        S_AXI_RDATA <= 0;

                    end

                    // STATUS
                    ADDR_STATUS: begin

                        S_AXI_RDATA <= {
                            {(C_S_AXI_DATA_WIDTH-4){1'b0}},
                            ccdpp_error,
                            ccdpp_input_ready,
                            ccdpp_done,
                            ccdpp_busy
                        };

                    end

                    // DATA_IN
                    ADDR_DATA_IN: begin

                        S_AXI_RDATA <= 0;

                    end

                    // DATA_OUT
                    ADDR_DATA_OUT: begin

                        S_AXI_RDATA <= {
                            {(C_S_AXI_DATA_WIDTH-8){1'b0}},
                            ccdpp_pixel_out
                        };

                    end

                    default: begin

                        S_AXI_RDATA <= 0;
                        S_AXI_RRESP <= 2'b10;

                    end

                endcase

            end else if (S_AXI_RVALID &&
                         S_AXI_RREADY) begin

                S_AXI_RVALID <= 1'b0;

            end

        end

    end


    //--------------------------------------------------
    // Instantiate CCDPP VHDL hardware module
    //--------------------------------------------------

    CCDPP u_ccdpp (

        .clk         (S_AXI_ACLK),
        .rst         (~S_AXI_ARESETN),

        .start       (ccdpp_start),
        .clear       (ccdpp_clear),

        .wr_pixel    (ccdpp_wr_pixel),
        .pixel_in    (ccdpp_pixel_in),

        .rd_pixel    (ccdpp_rd_pixel),
        .pixel_out   (ccdpp_pixel_out),

        .busy        (ccdpp_busy),
        .done        (ccdpp_done),
        .input_ready (ccdpp_input_ready),
        .error       (ccdpp_error)

    );

endmodule