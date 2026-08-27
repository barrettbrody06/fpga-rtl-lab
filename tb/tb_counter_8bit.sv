`timescale 1ns/1ps

module tb_counter_8bit;
    logic       clk;
    logic       reset;
    logic       enable;
    logic [7:0] count;

    counter_8bit dut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .count(count)
        );
    
    always #5 clk = ~clk;
    
    initial begin
    clk    = 0;
    reset  = 1;
    enable = 0;

    @(posedge clk);
    #1;
    if (count !== 8'b00000000)
        $error("FAILED: reset should set count to 0");

    reset  = 0;
    enable = 1;
    @(posedge clk);
    #1;
    if (count !== 8'b00000001)
        $error("FAILED: expected count = 1");

    @(posedge clk);
    #1;
    if (count !== 8'b00000010)
        $error("FAILED: expected count = 2");

    enable = 0;
    @(posedge clk);
    #1;
    if (count !== 8'b00000010)
        $error("FAILED: disabled counter should hold count = 2");

    enable = 1;
    @(posedge clk);
    #1;
    if (count !== 8'b00000011)
        $error("FAILED: expected count = 3 after re-enabling");

    reset = 1;
    @(posedge clk);
    #1;
    if (count !== 8'b00000000)
        $error("FAILED: reset should return count to 0");

    $display("PASSED: counter_8bit passed all checks.");
    $finish;
end
endmodule    
