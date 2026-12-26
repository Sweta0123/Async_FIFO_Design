//----------------DESCRIPTION-----------------
// Dual-port memory for an asynchronous FIFO.
// Data is written using the write clock and read
// using a separate read address, so writing and
// reading can happen independently.
//-------------------------------------------

// -------------PARAMETERS------------
// DATA_SIZE: Number of bits in each data word
// ADDR_SIZE: Number of address bits (depth = 2^ADDR_SIZE)
// -----------------------------------

module FIFO_memory #(parameter DATA_SIZE = 8,
    parameter ADDR_SIZE = 4)(
    output [DATA_SIZE-1:0] rdata,        // Output data - data to be read
    input [DATA_SIZE-1:0] wdata,         // Input data - data to be written
    input [ADDR_SIZE-1:0] waddr, raddr,  // Write and read address
    input wclk_en, wfull, wclk           // Write enable, FIFO full flag, write clock
    );

    localparam DEPTH = 1<<ADDR_SIZE;     // Depth of the FIFO memory
    reg [DATA_SIZE-1:0] mem [0:DEPTH-1]; // Memory array

    assign rdata = mem[raddr];           // Read data (no clock needed)

    always @(posedge wclk)
        if (wclk_en && !wfull) mem[waddr] <= wdata; // Write data

endmodule

// ---------------------------EXPLANATION---------------------------------
// Write: on the rising edge of wclk, wdata is stored at waddr, but only if
// wclk_en is high and the FIFO is not full. This prevents stored data from
// being overwritten.
// Read: rdata always shows the value stored at raddr. The read pointer
// module changes raddr to move to the next value.
// -----------------------------------------------------------------------
