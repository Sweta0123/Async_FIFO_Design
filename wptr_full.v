//-------------DESCRIPTION---------------------------
// Write pointer and full flag logic for the
// asynchronous FIFO. Works in the write clock domain.
//--------------------------------------------------

//-------------PARAMETERS---------------------------
// ADDR_SIZE: Number of address bits (depth = 2^ADDR_SIZE)
//--------------------------------------------------

module wptr_full #(parameter ADDR_SIZE = 4)(
    output reg wfull,                   // Full flag
    output [ADDR_SIZE-1:0] waddr,       // Write address
    output reg [ADDR_SIZE :0] wptr,     // Write pointer (Gray code)
    input [ADDR_SIZE :0] wq2_rptr,      // Read pointer (Gray), synchronized to write clock
    input winc, wclk, wrst_n            // Write request, write clock, active-low reset
    );

    reg [ADDR_SIZE:0] wbin;                     // Binary write pointer
    wire [ADDR_SIZE:0] wgray_next, wbin_next;   // Next pointer in Gray and binary
    wire wfull_val;                             // Next value of the full flag
    
    // Update the binary and Gray write pointers
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n)            // Reset the pointers
            {wbin, wptr} <= 0;
        else 
            {wbin, wptr} <= {wbin_next, wgray_next};
    end

    assign waddr = wbin[ADDR_SIZE-1:0];              // Memory write address
    assign wbin_next = wbin + (winc & ~wfull);       // Advance only if not full
    assign wgray_next = (wbin_next>>1) ^ wbin_next;  // Binary to Gray code

    // Full when the next write pointer matches the read pointer
    // with its top two bits inverted and the other bits equal
    assign wfull_val = (wgray_next=={~wq2_rptr[ADDR_SIZE:ADDR_SIZE-1], wq2_rptr[ADDR_SIZE-2:0]});

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n)            // FIFO is not full after reset
            wfull <= 1'b0;
        else 
            wfull <= wfull_val;
    end
endmodule

// ---------------------------EXPLANATION---------------------------------
// The binary pointer addresses the memory, and the Gray pointer is sent to
// the read clock domain because only one bit changes at a time. The FIFO is
// full when the writer is exactly one complete lap ahead of the reader.
// In Gray code, this appears as the top two bits being inverted while the
// remaining bits are equal.
// -----------------------------------------------------------------------
