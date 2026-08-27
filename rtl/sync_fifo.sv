module sync_fifo (
    input logic         clk,
    input logic         reset,
    input logic         wr_en,
    input logic [7:0]   wr_data,
    input logic         rd_en,
    
    output logic [7:0]  rd_data,
    output logic        full,
    output logic        empty
    );
    
    logic [7:0] memory [0:7];
    logic [2:0] write_ptr;
    logic [2:0] read_ptr;
    logic [3:0] count;

    assign empty = (count == 4'b0000);
    assign full = (count == 4'b1000);
    
    always_ff @(posedge clk) begin
        if (reset) begin
            write_ptr <= 3'b000;
            read_ptr <= 3'b000;
            count <= 4'b0000;
            rd_data <= 8'b00000000;
        end
    end
    
    
endmodule