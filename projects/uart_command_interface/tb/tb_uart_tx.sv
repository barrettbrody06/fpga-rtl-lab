`timescale 1ns/1ps

module tb_uart_tx;
    logic clk;
    logic reset;
    logic [7:0] data_bus;
    logic valid;
    
    logic tx_data;
    logic ready;
    
    localparam int CLK_FREQ = 1_000_000;
    localparam int BAUD_RATE = 100_000;
    localparam real PERIOD_NS = 1.0e9 / CLK_FREQ;
    localparam int CLK_PER_BIT = (CLK_FREQ + BAUD_RATE / 2) / BAUD_RATE;
    uart_tx #(
        .CLK_FREQ   (CLK_FREQ),
        .BAUD_RATE  (BAUD_RATE)
    ) dut (
        .clk        (clk),
        .reset      (reset),
        .data_bus   (data_bus),
        .valid      (valid),
        
        .tx_data    (tx_data),
        .ready      (ready)
    );
    
    initial begin
        clk = 1'b0;
        forever #(PERIOD_NS / 2.0) clk = ~clk;
    end
    
        int error_count = 0;

    //task apply_reset
    task automatic apply_reset();
        begin
            @(negedge clk);
            reset = 1'b1;
            valid = 1'b0;
            data_bus = 'x;
            repeat(5) @(posedge clk);
            reset = 1'b0;
            
            @(posedge clk);
            if (tx_data !== 1 || ready !==1) begin
                $error("ERROR: Apply reset failed: tx_data = %0b, ready = %0b.", tx_data, ready);
                error_count++;
            end
        end
    endtask
    
    task automatic send_byte(input logic [7:0] data); 
        begin
            @(negedge clk);
            valid = 1'b1;
            data_bus = data;
            while (valid) begin
                @(posedge clk);
                if(ready) begin
                    @(negedge clk);
                    valid = 1'b0;
                end
            end
        end
    endtask
    
    
    task automatic timing_dog(input int hang_time);
        begin
            repeat (hang_time) @(posedge clk);          // hang_time is in clock cycles
            $error("TIMEOUT: testbench did not finish within %0d cycles.", hang_time);
            $display("FAILED: oh my lord, the testbench hung.");
            $finish;
        end
    endtask
    
    

    //receive_frame
    task automatic receive_frame(output logic [9:0] frame);
        begin
            while (tx_data !== 0) @(negedge clk);
            
            repeat (CLK_PER_BIT / 2) @(negedge clk);
            @(negedge clk);
            repeat (10) begin
                frame = {tx_data, frame[9:1]};
                repeat (CLK_PER_BIT) @(negedge clk);
            end
        end
     endtask
    
    //send_and_check
    task automatic send_and_check(input logic [7:0] tsend_byte);
        begin
            logic [9:0] tframe = '0;
            fork
                send_byte(tsend_byte);
                receive_frame(tframe);
            join
            if ({1'b1, tsend_byte, 1'b0} !== tframe) begin
                $error("Frame mismatch for byte %h: expected %b, received %b", tsend_byte, {1'b1, tsend_byte, 1'b0}, tframe);
                error_count++;
            end
        end
    endtask
    //check_idle
    task automatic check_idle();
        begin
            if (ready !== 0 && reset !== 1) begin
                repeat (10*CLK_PER_BIT) begin
                    @(posedge clk);
                    if (tx_data !== 1) begin
                        $error("Idle state fail: tx_data = %b while idle.", tx_data);
                        error_count++;
                        break;                          // one failure is enough, stop checking
                    end
                end
            end
            else begin
                // A skipped check is not a pass: the DUT was not idle when the check started
                $error("check_idle skipped: DUT not idle (ready = %b, reset = %b).", ready, reset);
                error_count++;
            end
        end
    endtask

    //Test 5: a frame takes exactly 10 * CLK_PER_BIT cycles from acceptance to ready
    task automatic check_frame_timing(input logic [7:0] tsend_byte);
        int cycles;
        begin
            cycles = 0;
            fork
                send_byte(tsend_byte);
                begin
                    // no delay: catch the posedge where the DUT accepts the byte
                    @(posedge clk iff (valid === 1'b1 && ready === 1'b1));
                    #1;                                 // from here on, read values after each edge
                    while (ready !== 1'b1) begin
                        @(posedge clk);
                        #1;
                        cycles++;
                    end
                end
            join
            if (cycles != 10 * CLK_PER_BIT) begin
                $error("Frame timing wrong: accept to ready took %0d cycles, expected %0d.", cycles, 10 * CLK_PER_BIT);
                error_count++;
            end
        end
    endtask

    //valid raised mid-frame with a different byte is ignored
    task automatic check_busy_ignore(input logic [7:0] first_byte, input logic [7:0] second_byte);
        logic [9:0] tframe;
        begin
            tframe = '0;
            fork
                send_byte(first_byte);
                receive_frame(tframe);
                begin
                    @(negedge clk iff (ready === 1'b0));        // first frame started
                    repeat (3 * CLK_PER_BIT) @(negedge clk);    // mid-frame
                    data_bus = second_byte;
                    valid    = 1'b1;
                    repeat (2) @(negedge clk);                  // short pulse  give up
                    valid    = 1'b0;
                    data_bus = 'x;
                end
            join
            if ({1'b1, first_byte, 1'b0} !== tframe) begin
                $error("Busy test: in-flight frame corrupted. Expected %b, received %b", {1'b1, first_byte, 1'b0}, tframe);
                error_count++;
            end
            // the second byte must have been discarded, so the line stays idle afterward
            wait (ready === 1'b1);
            check_idle();
        end
    endtask

    //holding valid high after acceptance makes the DUT send the byte again
    task automatic check_valid_held(input logic [7:0] tsend_byte);
        int accepts;
        begin
            accepts = 0;
            fork
                begin
                    @(negedge clk);
                    data_bus = tsend_byte;
                    valid    = 1'b1;                            // careless producer: never drops valid
                    repeat (15 * CLK_PER_BIT) @(negedge clk);   // hold for 1.5 frames
                    valid    = 1'b0;
                    data_bus = 'x;
                end
                repeat (15 * CLK_PER_BIT + 2) begin
                    @(posedge clk);                             // no delay: the values the DUT sampled
                    if (valid === 1'b1 && ready === 1'b1) accepts++;
                end
            join
            wait (ready === 1'b1);                              // let the duplicate frame finish
            if (accepts != 2) begin
                $error("Held-valid test: expected the byte to be accepted twice, saw %0d.", accepts);
                error_count++;
            end
            else $display("Note: holding valid high sent byte %h twice, as the spec warns.", tsend_byte);
        end
    endtask

initial begin
    fork
        timing_dog(5000);  
    join_none

    apply_reset();
    check_idle();

    send_and_check(8'hA5);
    send_and_check(8'h5A);
    send_and_check(8'h00);
    send_and_check(8'hFF);

    check_frame_timing(8'hC3);
    check_busy_ignore(8'h3C, 8'h81);
    check_valid_held(8'h66);

    if (error_count == 0) $display("PASSED: holy moly no errors.");
    else                  $display("FAILED: oh my lord %0d errors.", error_count);
    
    #100
    $finish;
end




endmodule