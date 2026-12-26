//--------------DESCRIPTION-----------------
// Self-checking testbench for the asynchronous FIFO.
// It runs 9 test cases and prints PASS or FAIL for each.
//-------------------------------------------

`timescale 1ns/1ps
module FIFO_tb;
    parameter DSIZE = 8;            // Data width
    parameter ASIZE = 3;            // Address width
    parameter DEPTH = 1 << ASIZE;   // FIFO depth (8 locations)

    reg  [DSIZE-1:0] wdata = 0;
    reg  winc = 0, rinc = 0, wclk = 0, rclk = 0;
    reg  wrst_n = 1, rrst_n = 1;
    wire [DSIZE-1:0] rdata;
    wire wfull, rempty;

    // Design under test
    FIFO #(DSIZE, ASIZE) dut (.rdata(rdata), .wfull(wfull), .rempty(rempty),
        .wdata(wdata), .winc(winc), .wclk(wclk), .wrst_n(wrst_n),
        .rinc(rinc), .rclk(rclk), .rrst_n(rrst_n));

    // Two different clocks: write is twice as fast as read
    always #5  wclk = ~wclk;
    always #10 rclk = ~rclk;

    // Reference model: remembers what should come out, in order
    reg [DSIZE-1:0] expected [0:1023];
    integer wr = 0, rd = 0, errors = 0;

    // Record every value the FIFO accepts
    always @(posedge wclk)
        if (wrst_n && winc && !wfull) begin
            expected[wr] = wdata;
            wr = wr + 1;
        end

    // Compare every value read with the recorded value
    always @(posedge rclk)
        if (rrst_n && rinc && !rempty) begin
            if (rdata !== expected[rd]) begin
                errors = errors + 1;
                $display("ERROR: read %h, expected %h", rdata, expected[rd]);
            end
            rd = rd + 1;
        end

    // Print the result of one test
    task check(input condition, input [8*40-1:0] name);
        if (condition) $display("PASS: %0s", name);
        else begin
            $display("FAIL: %0s", name);
            errors = errors + 1;
        end
    endtask

    // Reset both sides of the FIFO and the reference model
    task reset_fifo;
        begin
            winc = 0; rinc = 0;
            wrst_n = 0; rrst_n = 0;
            #40;
            wrst_n = 1; rrst_n = 1;
            wr = 0; rd = 0;
            #40;
        end
    endtask

    // Attempt n writes of random data
    task write_data(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge wclk);
                wdata = $random;
                winc = 1;
            end
            @(negedge wclk) winc = 0;
        end
    endtask

    // Attempt n reads
    task read_data(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge rclk);
                rinc = 1;
            end
            @(negedge rclk) rinc = 0;
        end
    endtask

    // Test sequence
    initial begin
        $dumpfile("dump.vcd");      // Save waveform for EPWave
        $dumpvars;

        #10 reset_fifo;
        check(rempty && !wfull, "1. Reset: empty and not full");

        write_data(4); #100;
        read_data(4);  #100;
        check(wr == 4 && rd == 4 && rempty, "2. Write then read");

        write_data(DEPTH); #100;
        check(wfull, "3. FIFO becomes full");

        write_data(3); #100;
        check(wr - rd == DEPTH && wfull, "4. Write when full is ignored");

        read_data(DEPTH); #100;
        check(rd == wr && rempty, "5. All data read, FIFO empty");

        read_data(3); #100;
        check(rd == wr && rempty, "6. Read when empty is ignored");

        // Run writing and reading at the same time
        fork
            write_data(50);
            read_data(60);
        join
        #100 read_data(DEPTH); #100;    // Read anything left over
        check(rd == wr && rempty, "7. Write and read together");

        write_data(5); #100;
        reset_fifo;
        check(rempty && !wfull, "8. Reset while data is stored");

        write_data(3); #100;
        read_data(3);  #100;
        check(rd == 3 && rempty, "9. Works again after reset");

        if (errors == 0) $display("ALL TESTS PASSED");
        else $display("TESTS FAILED: %0d errors", errors);
        $finish;
    end
endmodule
