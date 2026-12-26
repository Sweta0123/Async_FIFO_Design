// -----------------DESCRIPTION------------------
// Two flip-flop synchronizer.
// It safely passes a pointer from one clock domain
// to another in the asynchronous FIFO.
// ----------------------------------------------

// -------------PARAMETERS------------
// SIZE: Number of bits in the signal being synchronized
// -----------------------------------

module two_ff_sync #(parameter SIZE = 4)( 
    output reg [SIZE-1:0] q2,   // Synchronized output (second flip-flop)
    input [SIZE-1:0] din,       // Input from the other clock domain
    input clk, rst_n            // Destination clock and active-low reset
    );

    reg [SIZE-1:0] q1;          // Output of the first flip-flop

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) 
            {q2, q1} <= 0;          // Reset both flip-flops
        else 
            {q2, q1} <= {q1, din};  // din -> q1 -> q2
    end 

endmodule

// ---------------------------EXPLANATION---------------------------------
// The input din changes with a different clock, so q1 may become unstable
// (metastable) if din changes close to the clock edge. q1 gets one clock
// cycle to settle before q2 captures it, which greatly reduces the risk.
// The FIFO pointers are sent in Gray code, where only one bit changes at
// a time, so the receiving side sees either the old or the new pointer.
// -----------------------------------------------------------------------
