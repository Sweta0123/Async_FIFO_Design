//--------------DESCRIPTION-----------------
// Top module of an asynchronous FIFO.
// It transfers data safely between two independent
// clock domains and connects all the submodules.
//-------------------------------------------

// -------------PARAMETERS------------
// DSIZE: Number of bits in each data word
// ASIZE: Number of address bits (depth = 2^ASIZE)
// -----------------------------------

module FIFO #(parameter DSIZE = 8,
    parameter ASIZE = 4)(
    output [DSIZE-1:0] rdata,       // Data read from the FIFO
    output wfull,                   // High when the FIFO is full
    output rempty,                  // High when the FIFO is empty
    input [DSIZE-1:0] wdata,        // Data to be written
    input winc, wclk, wrst_n,       // Write request, write clock, write reset (active low)
    input rinc, rclk, rrst_n        // Read request, read clock, read reset (active low)
    );

    wire [ASIZE-1:0] waddr, raddr;                  // Memory addresses
    wire [ASIZE:0] wptr, rptr, wq2_rptr, rq2_wptr;  // Gray pointers, original and synchronized

    two_ff_sync #(ASIZE+1) sync_r2w (       // Read pointer synchronized to write clock
        .q2(wq2_rptr), 
        .din(rptr),
        .clk(wclk), 
        .rst_n(wrst_n)
    );

    two_ff_sync #(ASIZE+1) sync_w2r (       // Write pointer synchronized to read clock
        .q2(rq2_wptr), 
        .din(wptr),
        .clk(rclk), 
        .rst_n(rrst_n)
    );

    FIFO_memory #(DSIZE, ASIZE) fifomem(    // Dual-port memory
        .rdata(rdata), 
        .wdata(wdata),
        .waddr(waddr), 
        .raddr(raddr),
        .wclk_en(winc), 
        .wfull(wfull),
        .wclk(wclk)
    );

    rptr_empty #(ASIZE) rptr_empty(         // Read pointer and empty flag
        .rempty(rempty),
        .raddr(raddr),
        .rptr(rptr), 
        .rq2_wptr(rq2_wptr),
        .rinc(rinc), 
        .rclk(rclk),
        .rrst_n(rrst_n)
    );

    wptr_full #(ASIZE) wptr_full(           // Write pointer and full flag
        .wfull(wfull), 
        .waddr(waddr),
        .wptr(wptr), 
        .wq2_rptr(wq2_rptr),
        .winc(winc), 
        .wclk(wclk),
        .wrst_n(wrst_n)
    );

endmodule

// ---------------------------EXPLANATION---------------------------------
// Write side: data is stored in memory on wclk when winc is high and the
// FIFO is not full.
// Read side: rdata shows the oldest unread value while the FIFO is not
// empty. rinc moves to the next value on rclk.
// Each pointer is passed to the other clock domain through a two flip-flop
// synchronizer. Because of this delay, wfull and rempty may stay high for
// a few extra clock cycles, which is safe.
// -----------------------------------------------------------------------
