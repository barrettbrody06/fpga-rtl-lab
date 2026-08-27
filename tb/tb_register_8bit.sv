`timescale 1ns / 1ps

module tb_register_8bit;
    logic       clk;
    logic       reset;
    logic [7:0] data_in;
    logic [7:0] data_out;
    
    register_8bit dut (
        .clk(clk),
        .reset(reset),
        .data_in(data_in),
        .data_out(data_out)
        );
     
     always #5 clk = ~clk;
     
     initial begin
        clk = 0;
        reset = 1;
        data_in = 8'b10101010;
        
        @(posedge clk);
        #1;
        if (data_out !== 8'b00000000)
            $error("Failed expected data_out = 8'b00000000");
        
        #10;
        reset = 0;
        
        @(posedge clk);
        #1;
        if (data_out !== 8'b10101010)
            $error("Failed expected data_out = 8'b10101010");
        
        #10;
        data_in = 8'b01010101;

        @(posedge clk);
        #1;
        if (data_out !== 8'b01010101)
            $error("Failed expected data_out = 8'b01010101");
            
        #10;
        $display("PASS: register_8bit");
        $finish;
     end
     
endmodule
