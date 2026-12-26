//---------------DESCRIPTION-----------------------
// Read pointer and empty flag logic for the
// asynchronous FIFO. Works in the read clock domain.
//--------------------------------------------------

//-------------PARAMETERS---------------------------
// ADDR_SIZE: Number of address bits (depth = 2^ADDR_SIZE)
//--------------------------------------------------

module rptr_empty #(parameter ADDR_SIZE = 4)(
    output reg rempty,                  // Empty flag
    output [ADDR_SIZE-1:0] raddr,       // Read address
    output reg [ADDR_SIZE :0] rptr,     // Read pointer (Gray code)
    input [ADDR_SIZE :0] rq2_wptr,      // Write pointer (Gray), synchronized to read clock
    input rinc, rclk, rrst_n            // Read request, read clock, active-low reset
    );

    reg [ADDR_SIZE:0] rbin;                     // Binary read pointer
    wire [ADDR_SIZE:0] rgray_next, rbin_next;   // Next pointer in Gray and binary
    wire rempty_val;                            // Next value of the empty flag

    // Update the binary and Gray read pointers
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n)                // Reset the pointers
            {rbin, rptr} <= 0;
        else 
            {rbin, rptr} <= {rbin_next, rgray_next};
    end

    assign raddr = rbin[ADDR_SIZE-1:0];                 // Memory read address
    assign rbin_next = rbin + (rinc & ~rempty);         // Advance only if not empty
    assign rgray_next = (rbin_next>>1) ^ rbin_next;     // Binary to Gray code

    // FIFO is empty when the read pointer catches up with the write pointer
    assign rempty_val = (rgray_next == rq2_wptr);

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n)                // FIFO is empty after reset
            rempty <= 1'b1;
        else 
            rempty <= rempty_val;
    end
endmodule

// ---------------------------EXPLANATION---------------------------------
// The pointer has one extra bit beyond the address, which helps tell a
// full FIFO apart from an empty one. The binary pointer addresses the
// memory, and the Gray pointer is sent to the write clock domain because
// only one bit changes at a time. rempty is set when the next read pointer
// equals the synchronized write pointer.
// -----------------------------------------------------------------------
