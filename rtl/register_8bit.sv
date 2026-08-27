module register_8bit (
    input logic     clk,
    input logic     reset,
    input logic [7:0] data_in,
    output logic [7:0] data_out
    );
    
    always_ff @(posedge clk) begin
        if (reset)
            data_out <= 8'b00000000;
        else
            data_out <= data_in;
    end
endmodule