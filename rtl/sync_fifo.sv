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
    logic write_accept;
    logic read_accept;
    
    assign empty = (count == 4'b0000);
    assign full = (count == 4'b1000);
    
    assign write_accept = wr_en && !full;
    assign read_accept = rd_en && !empty;
    
    always_ff @(posedge clk) begin
        if (reset) begin
            write_ptr <= 3'b000;
            read_ptr <= 3'b000;
            count <= 4'b0000;
            rd_data <= 8'b00000000;
        end
        
        else begin
            if (write_accept) begin
                memory[write_ptr] <= wr_data;
                write_ptr <= write_ptr + 1'b1;
            end
            
            if (read_accept) begin
                rd_data <= memory[read_ptr];
                read_ptr <= read_ptr + 1'b1;
            end
            
            case ({write_accept, read_accept})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
            endcase
            
        end
        
        
            
            
    end 
    
    

    
endmodule