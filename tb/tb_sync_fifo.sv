`timescale 1ns/1ps

module tb_sync_fifo;
    logic   clk;
    logic   reset;
    logic   wr_en;
    logic   rd_en;
    logic [7:0] wr_data;
    logic [7:0] rd_data;
    logic   empty;
    logic   full;
    logic [7:0] received_data;

    sync_fifo dut (
        .clk    (clk),
        .reset  (reset),
        .wr_en  (wr_en),
        .rd_en  (rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .empty  (empty),
        .full   (full)
        );
    
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end
    
    task write_fifo(input logic [7:0] data);
        begin
            @(negedge clk);
            wr_en = 1'b1;
            rd_en = 1'b0;
            wr_data = data;
            
            @(negedge clk);
            wr_en = 1'b0;
        end
    endtask 
    
    task read_fifo(output logic [7:0] data);
        begin
            @(negedge clk);
            rd_en = 1'b1;
            wr_en = 1'b0;
            
            @(posedge clk);
            #1;
            data = rd_data;
            
            @(negedge clk);
            rd_en = 1'b0;
        end
    endtask
    
    initial begin
        reset = 1'b1;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 8'h00;
        
        @(posedge clk);
        #1;
        //check reset
        if (!empty || full) begin
            $error("Reset failed: expected empty=1 and full=0");
        end

        // release reset on a falling edge, away from the sampling edge
        @(negedge clk);
        reset = 1'b0;
        
        //write 3vals for test
        write_fifo(8'h0C);
        write_fifo(8'h63);
        write_fifo(8'h07);
       
        //check it
        if (empty || full) begin
            $error("Flag error for 3writes: empty and full should be 0");
        end
       
        // Read and check FIFO ordering.
        read_fifo(received_data);
        if (received_data !== 8'h0C) begin
            $error("First read failed: got %h, expected 0C", received_data);
        end
        
        read_fifo(received_data);
        if (received_data !== 8'h63) begin
            $error("Second read failed: got %h, expected 63", received_data);
        end
        
        read_fifo(received_data);
        if (received_data !== 8'h07) begin
            $error("Third read failed: got %h, expected 07", received_data);
        end
        
        // FIFO should now be empty.
        if (!empty || full) begin
            $error("Empty-state error: expected empty=1 and full=0");
        end
        
        $display("Basic FIFO test passed.");
        
        // Fill all 8 FIFO locations.
        write_fifo(8'h10);
        write_fifo(8'h11);
        write_fifo(8'h12);
        write_fifo(8'h13);
        write_fifo(8'h14);
        write_fifo(8'h15);
        write_fifo(8'h16);
        write_fifo(8'h17);
        
        // FIFO must be full.
        if (!full || empty) begin
            $error("Full-state error: expected full=1 and empty=0");
        end
        
        $display("Full flag test passed.");
        // write one more value while the FIFO is full
        write_fifo(8'hFF);
        
        // the FIFO should still say full after rejecting the write
        if (!full || empty) begin
            $error("Overflow protection failed: FIFO should remain full");
        end
        
        $display("Overflow protection test passed.");
        #10;
        $finish;
    end
    




endmodule