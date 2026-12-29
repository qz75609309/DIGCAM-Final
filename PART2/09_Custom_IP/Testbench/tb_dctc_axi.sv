`timescale 1ns / 1ps

module tb_dctc_axi;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rstn = 0;

    reg [3:0] awaddr = 0;
    reg awvalid = 0;
    wire awready;

    reg [31:0] wdata = 0;
    reg [3:0] wstrb = 4'hF;
    reg wvalid = 0;
    wire wready;

    wire [1:0] bresp;
    wire bvalid;
    reg bready = 0;

    reg [3:0] araddr = 0;
    reg arvalid = 0;
    wire arready;

    wire [31:0] rdata;
    wire [1:0] rresp;
    wire rvalid;
    reg rready = 0;

    localparam CONTROL  = 4'h0;
    localparam STATUS   = 4'h4;
    localparam DATA_IN  = 4'h8;
    localparam DATA_OUT = 4'hC;

    DCTC_v1_0 dut (

        .s00_axi_aclk(clk),
        .s00_axi_aresetn(rstn),

        .s00_axi_awaddr(awaddr),
        .s00_axi_awprot(3'b000),
        .s00_axi_awvalid(awvalid),
        .s00_axi_awready(awready),

        .s00_axi_wdata(wdata),
        .s00_axi_wstrb(wstrb),
        .s00_axi_wvalid(wvalid),
        .s00_axi_wready(wready),

        .s00_axi_bresp(bresp),
        .s00_axi_bvalid(bvalid),
        .s00_axi_bready(bready),

        .s00_axi_araddr(araddr),
        .s00_axi_arprot(3'b000),
        .s00_axi_arvalid(arvalid),
        .s00_axi_arready(arready),

        .s00_axi_rdata(rdata),
        .s00_axi_rresp(rresp),
        .s00_axi_rvalid(rvalid),
        .s00_axi_rready(rready)

    );


    //--------------------------------------------------
    // Q6 cosine lookup table
    //--------------------------------------------------

    integer cos_table [0:7][0:7] = '{

        '{64, 62, 59, 53, 45, 35, 24, 12},
        '{64, 53, 24,-12,-45,-62,-59,-35},
        '{64, 35,-24,-62,-45, 12, 59, 53},
        '{64, 12,-59,-35, 45, 53,-24,-62},
        '{64,-12,-59, 35, 45,-53,-24, 62},
        '{64,-35,-24, 62,-45,-12, 59,-53},
        '{64,-53, 24, 12,-45, 62,-59, 35},
        '{64,-62, 59,-53, 45,-35, 24,-12}

    };

    integer pixels [0:63];

    integer image [0:63][0:129];

    integer corrected [0:63][0:127];

    integer matched_count = 0;
    integer tested_blocks = 0;


    //--------------------------------------------------
    // AXI write
    //--------------------------------------------------

    task automatic axi_write(

        input [3:0] addr,
        input [31:0] value

    );

        bit aw_seen;
        bit w_seen;

        begin

            aw_seen = 0;
            w_seen = 0;

            @(negedge clk);

            awaddr  = addr;
            awvalid = 1;

            wdata  = value;
            wstrb  = 4'hF;
            wvalid = 1;

            while (!aw_seen || !w_seen) begin

                @(posedge clk);

                if (awvalid && awready)
                    aw_seen = 1;

                if (wvalid && wready)
                    w_seen = 1;

                @(negedge clk);

                if (aw_seen)
                    awvalid = 0;

                if (w_seen)
                    wvalid = 0;

            end

            bready = 1;

            do begin

                @(posedge clk);

            end while (!bvalid);

            if (bresp != 2'b00)
                $fatal(1, "AXI write error");

            @(negedge clk);

            bready = 0;

        end

    endtask


    //--------------------------------------------------
    // AXI read
    //--------------------------------------------------

    task automatic axi_read(

        input [3:0] addr,
        output reg [31:0] value

    );

        begin

            @(negedge clk);

            araddr  = addr;
            arvalid = 1;

            do begin

                @(posedge clk);

            end while (!arready);

            @(negedge clk);

            arvalid = 0;
            rready = 1;

            do begin

                @(posedge clk);

            end while (!rvalid);

            value = rdata;

            if (rresp != 2'b00)
                $fatal(1, "AXI read error");

            @(negedge clk);

            rready = 0;

        end

    endtask


    //--------------------------------------------------
    // Reference Q6 multiplication
    //--------------------------------------------------

    function automatic integer qmul(

        input integer a,
        input integer b

    );

        begin

            qmul = (a * b) >>> 6;

        end

    endfunction


    //--------------------------------------------------
    // Convert to signed 8-bit
    //--------------------------------------------------

    function automatic integer signed8(

        input integer value

    );

        integer temp;

        begin

            temp = value & 255;

            if (temp >= 128)
                temp = temp - 256;

            signed8 = temp;

        end

    endfunction


    //--------------------------------------------------
    // Reference DCT
    // Same calculation as Implementation 3
    //--------------------------------------------------

    function automatic integer reference_dct(

        input integer u,
        input integer v

    );

        integer x;
        integer j;
        integer s;
        integer r;

        begin

            r = 0;

            for (x = 0; x < 8; x = x + 1) begin

                s = 0;

                for (j = 0; j < 8; j = j + 1) begin

                    s = s + qmul(

                        pixels[x*8+j] * 64,

                        cos_table[j][v]

                    );

                end

                r = r + qmul(s, cos_table[x][u]);

            end

            r = qmul(r, 16);

            r = qmul(r, (u == 0) ? 45 : 64);

            r = qmul(r, (v == 0) ? 45 : 64);

            reference_dct = r / 64;

        end

    endfunction


    //--------------------------------------------------
    // Test one 8x8 block
    //--------------------------------------------------

    task automatic test_block;

        integer i;
        integer u;
        integer v;
        integer expected;
        integer actual;
        integer timeout;

        reg [31:0] status;
        reg [31:0] data;

        begin

            axi_read(STATUS, status);

            if (status !== 32'h4)
                $fatal(1, "DCTC not ready");

            // Send 64 input pixels
            for (i = 0; i < 64; i = i + 1) begin

                axi_write(

                    DATA_IN,

                    pixels[i] & 32'hFF

                );

            end

            axi_read(STATUS, status);

            if (status !== 32'h0)
                $fatal(1, "Invalid input status");

            // Start DCT
            axi_write(CONTROL, 32'h1);

            timeout = 0;

            // Wait for done
            do begin

                axi_read(STATUS, status);

                if (status[3])
                    $fatal(1, "DCTC hardware error");

                timeout = timeout + 1;

                if (timeout > 2000)
                    $fatal(1, "DCTC timeout");

            end while (!status[1]);

            // Check all 64 coefficients
            for (u = 0; u < 8; u = u + 1) begin

                for (v = 0; v < 8; v = v + 1) begin

                    expected = reference_dct(u,v);

                    axi_read(DATA_OUT, data);

                    actual = $signed(data[15:0]);

                    if (data[31:16] !== 16'h0000)
                        $fatal(1, "Invalid upper bits");

                    if (actual !== expected) begin

                        $fatal(1,
                            "Mismatch block=%0d u=%0d v=%0d expected=%0d actual=%0d",
                            tested_blocks,
                            u,
                            v,
                            expected,
                            actual
                        );

                    end

                    matched_count =
                        matched_count + 1;

                end

            end

            axi_read(STATUS, status);

            if (status !== 32'h4)
                $fatal(1, "Invalid final status");

            tested_blocks = tested_blocks + 1;

        end

    endtask


    //--------------------------------------------------
    // Test procedure
    //--------------------------------------------------

    integer i;
    integer b;
    integer fd;
    integer row;
    integer col;
    integer br;
    integer bc;
    integer x;
    integer y;
    integer bias;
    integer value;
    integer scan_result;

    initial begin

        repeat (10) @(negedge clk);

        rstn = 1;

        repeat (5) @(negedge clk);

        axi_write(CONTROL, 32'h2);


        //----------------------------------------------
        // Test 1: All zeros
        //----------------------------------------------

        for (i = 0; i < 64; i = i + 1)
            pixels[i] = 0;

        test_block();


        //----------------------------------------------
        // Test 2: Maximum positive pixels
        //----------------------------------------------

        for (i = 0; i < 64; i = i + 1)
            pixels[i] = 127;

        test_block();


        //----------------------------------------------
        // Test 3: Maximum negative pixels
        //----------------------------------------------

        for (i = 0; i < 64; i = i + 1)
            pixels[i] = -128;

        test_block();


        //----------------------------------------------
        // Test 4: Alternating positive and negative
        //----------------------------------------------

        for (i = 0; i < 64; i = i + 1)
            pixels[i] = (i % 2) ? 127 : -128;

        test_block();


        //----------------------------------------------
        // Additional test blocks
        //----------------------------------------------

        for (b = 0; b < 4; b = b + 1) begin

            for (i = 0; i < 64; i = i + 1)

                pixels[i] =

                    ((i*37 + b*53) % 256) - 128;

            test_block();

        end

        $display("Synthetic blocks passed: %0d",
                 tested_blocks);


        //----------------------------------------------
        // Optional: Teacher image test
        //----------------------------------------------

        fd = $fopen(
            "D:/HWSWdesign/DIGCAM/image.txt",
            "r"
        );

        if (fd != 0) begin

            for (row = 0; row < 64; row = row + 1) begin

                for (col = 0; col < 130; col = col + 1) begin

                    scan_result =
                        $fscanf(fd, "%d", value);

                    if (scan_result != 1)
                        $fatal(1, "Image read error");

                    image[row][col] = value;

                end

            end

            $fclose(fd);


            // Software equivalent of CCDPP
            for (row = 0; row < 64; row = row + 1) begin

                bias = (

                    image[row][128] +
                    image[row][129]

                ) / 2;

                for (col = 0; col < 128; col = col + 1)

                    corrected[row][col] =

                        signed8(
                            image[row][col] - bias
                        );

            end


            // Process all 128 image blocks
            for (br = 0; br < 8; br = br + 1) begin

                for (bc = 0; bc < 16; bc = bc + 1) begin

                    for (x = 0; x < 8; x = x + 1) begin

                        for (y = 0; y < 8; y = y + 1) begin

                            pixels[x*8+y] =

                                corrected[br*8+x]
                                         [bc*8+y];

                        end

                    end

                    test_block();

                end

            end

            $display("Teacher image blocks passed: 128");

            $display("Teacher image coefficients matched: 8192");

        end else begin

            $display("Teacher image not found; synthetic tests only");

        end


        //----------------------------------------------
        // Final result
        //----------------------------------------------

        $display("===================================");

        $display("Tested blocks: %0d", tested_blocks);

        $display("Matched DCT coefficients: %0d",
                 matched_count);

        $display("DCTC_AXI_TEST_PASS");

        $display("===================================");

        $finish;

    end


    //--------------------------------------------------
    // Global simulation timeout
    //--------------------------------------------------

    initial begin

        #20000000;

        $fatal(1, "Global simulation timeout");

    end

endmodule