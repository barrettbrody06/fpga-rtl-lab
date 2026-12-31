`timescale 1ns/1ps
`default_nettype none

module uart_tx #(
    parameter int CLK_FREQ = 50_000_000,
    parameter int BAUD_RATE = 115_200
    ) (
    input wire logic clk,
    input wire logic reset,
    input wire logic [7:0] data_bus,
    input wire logic valid,
    
    output logic tx_data,
    output logic ready
);
localparam int CLK_PER_BIT = (CLK_FREQ + (BAUD_RATE / 2)) /BAUD_RATE;

logic [9:0] frame;
logic [($clog2(CLK_PER_BIT) - 1):0] baud_cnt;
logic [3:0] bit_cnt;
logic send_frame;

typedef enum logic {IDLE, BUSY} state_t;
state_t state;

assign ready = (state == IDLE) && !reset;
assign send_frame = (valid && (state == IDLE));
assign tx_data = frame[0];

always_ff @(posedge clk) begin
    if (reset) begin        //branch for my reset
        frame <= '1;
        baud_cnt <= '0;
        bit_cnt <= '0;
        state <= IDLE;
    end
        
    else if (send_frame) begin       //branch for load stage
        frame <= {1'b1, data_bus, 1'b0};
        baud_cnt <= '0;
        bit_cnt <= '0;
        state <= BUSY;
    end 
    
    else if (state == BUSY) begin   //branch for transmitting
        baud_cnt <= baud_cnt + 1'b1;
        if (baud_cnt == (CLK_PER_BIT - 1)) begin        
             frame <= {1'b1, frame[9:1]};
             baud_cnt <= '0;
             if (bit_cnt == 9) begin
                state <= IDLE;
                bit_cnt <= '0;
             end
             else bit_cnt <= bit_cnt + 1'b1;
        end
             
    end
    
end

endmodule

`default_nettype wire
