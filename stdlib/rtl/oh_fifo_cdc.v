//#############################################################################
//# Function: Clock domain crossing FIFO                                      #
//#############################################################################
//# Author:   Andreas Olofsson                                                #
//# License:  MIT (see LICENSE file in OH! repository)                        #
//#############################################################################

module oh_fifo_cdc
  #(parameter DW     = 32,           // fifo width (legacy name, was N upstream)
    parameter DEPTH  = 32,           // fifo depth
    parameter TARGET = "DEFAULT",    // synthesis/sim target
    parameter AW     = $clog2(DEPTH) // rd_count width (derived)
    )
   (
    input 	    nreset,     // async active low reset
    //Write Side
    input 	    clk_in,     // write clock
    input 	    access_in,  // write valid (legacy name)
    input [DW-1:0]  packet_in,  // write packet
    output 	    wait_out,   // write pushback (legacy, active-high stall)
    //Read Side
    input 	    clk_out,    // read clock
    output reg 	    access_out, // read valid (legacy name)
    output [DW-1:0] packet_out, // read packet
    input 	    wait_in,    // read pushback (legacy, active-high stall)
    //Status
    output 	    prog_full,  // fifo is half full
    output 	    full,       // fifo is full
    output 	    empty       // fifo is empty
    );

   // wire declarations
   wire   wr_en;
   wire   rd_en;
   wire   wr_almost_full;
   wire   wr_full;
   wire   wr_prog_full;
   wire   nreset_out;

   // FIFO control logic (legacy wait_* signals are active-high stall,
   // inverse of upstream's ready_* semantics)
   assign wr_en    = access_in;
   assign rd_en    = ~empty & ~wait_in;
   assign wait_out = (wr_almost_full | wr_full | wr_prog_full);

   //async asser, sync deassert of reset
   oh_rsync #(.TARGET(TARGET))
   sync_reset(.nrst_out  (nreset_out),
              .clk       (clk_out),
              .nrst_in   (nreset));

   //align valid signal with FIFO read delay
   always @ (posedge clk_out or negedge nreset_out)
     if(!nreset_out)
       access_out <= 1'b0;
     else if(~wait_in)
       access_out <= rd_en;

   // parametric async fifo
   oh_fifo_async  #(.TARGET(TARGET),
		    .DEPTH(DEPTH),
		    .N(DW))
   oh_fifo_async (.rd_clk		(clk_out),
		  .rd_dout		(packet_out[DW-1:0]),
		  .wr_clk		(clk_in),
		  .wr_din		(packet_in[DW-1:0]),
		  .wr_count		(),
		  .rd_count		(),
		  .rd_empty		(empty),
		  /*AUTOINST*/
		  // Outputs
		  .wr_full		(wr_full),
		  .wr_almost_full	(wr_almost_full),
		  .wr_prog_full		(wr_prog_full),
		  // Inputs
		  .nreset		(nreset),
		  .wr_en		(wr_en),
		  .rd_en		(rd_en));

endmodule // oh_fifo_cdc
// Local Variables:
// verilog-library-directories:("." "../fpga/" "../dv")
// End:
