// ==========================================================
// BOARD 1 TRANSMITTER: PC 1 -> UART RX -> MORSE -> LED
// ==========================================================
module uart_rx #(parameter CLK_FREQ = 100_000_000, parameter BAUD = 9600) (
    input clk, input rx, output reg [7:0] data, output reg done
);
    localparam CLKS_PER_BIT = CLK_FREQ / BAUD;
    reg [15:0] clk_cnt = 0; reg [3:0] bit_idx = 0; reg [7:0] rx_shift = 0; reg [1:0] state = 0;
    always @(posedge clk) begin
        done <= 0;
        case (state)
            0: if (rx == 0) begin state <= 1; clk_cnt <= 0; end
            1: if (clk_cnt == CLKS_PER_BIT/2) begin state <= 2; clk_cnt <= 0; bit_idx <= 0; end else clk_cnt <= clk_cnt + 1;
            2: if (clk_cnt == CLKS_PER_BIT) begin clk_cnt <= 0; rx_shift[bit_idx] <= rx;
                    if (bit_idx == 7) state <= 3; else bit_idx <= bit_idx + 1;
               end else clk_cnt <= clk_cnt + 1;
            3: begin data <= rx_shift; done <= 1; state <= 0; end
        endcase
    end
endmodule

module top_tx (
    input  clk,
    input  RsRx,      // C4 (From PC 1)
    output tx_led     // JA[0] (To External LED or Line)
);

    reg rx_q1 = 1'b1, rx_sync = 1'b1;
    always @(posedge clk) begin rx_q1 <= RsRx; rx_sync <= rx_q1; end

    wire [7:0] rx_data;
    wire rx_done;
    uart_rx u_rx (.clk(clk), .rx(rx_sync), .data(rx_data), .done(rx_done));

    // SPEED SETTING (0.5s per unit at 100MHz clock)
    localparam UNIT = 50_000_000; 

    reg [31:0] timer = 0;
    reg [23:0] pattern = 0; 
    reg [4:0]  count = 0;
    reg morse_busy = 0;

    always @(posedge clk) begin
        if (rx_done && !morse_busy) begin
            morse_busy <= 1;
            timer <= 0;
            case (rx_data)
                // Letters
                "A", "a": begin pattern <= 24'b10111000_00000000_00000000; count <= 8; end
                "B", "b": begin pattern <= 24'b11101010_10000000_00000000; count <= 12; end
                "C", "c": begin pattern <= 24'b11101011_10100000_00000000; count <= 14; end
                "D", "d": begin pattern <= 24'b11101010_00000000_00000000; count <= 10; end
                "E", "e": begin pattern <= 24'b10000000_00000000_00000000; count <= 4; end
                "F", "f": begin pattern <= 24'b10101110_10000000_00000000; count <= 12; end
                "G", "g": begin pattern <= 24'b11101110_10000000_00000000; count <= 12; end
                "H", "h": begin pattern <= 24'b10101010_00000000_00000000; count <= 10; end
                "I", "i": begin pattern <= 24'b10100000_00000000_00000000; count <= 6; end
                "J", "j": begin pattern <= 24'b10111011_10111000_00000000; count <= 16; end
                "K", "k": begin pattern <= 24'b11101011_10000000_00000000; count <= 12; end
                "L", "l": begin pattern <= 24'b10111010_10000000_00000000; count <= 12; end
                "M", "m": begin pattern <= 24'b11101110_00000000_00000000; count <= 10; end
                "N", "n": begin pattern <= 24'b11101000_00000000_00000000; count <= 8; end
                "O", "o": begin pattern <= 24'b11101110_11100000_00000000; count <= 14; end
                "P", "p": begin pattern <= 24'b10111011_10100000_00000000; count <= 14; end
                "Q", "q": begin pattern <= 24'b11101110_10111000_00000000; count <= 16; end
                "R", "r": begin pattern <= 24'b10111010_00000000_00000000; count <= 10; end
                "S", "s": begin pattern <= 24'b10101000_00000000_00000000; count <= 8; end
                "T", "t": begin pattern <= 24'b11100000_00000000_00000000; count <= 6; end
                "U", "u": begin pattern <= 24'b10101110_00000000_00000000; count <= 10; end
                "V", "v": begin pattern <= 24'b10101011_10000000_00000000; count <= 12; end
                "W", "w": begin pattern <= 24'b10111011_10000000_00000000; count <= 12; end
                "X", "x": begin pattern <= 24'b11101010_11100000_00000000; count <= 14; end
                "Y", "y": begin pattern <= 24'b11101011_10111000_00000000; count <= 16; end
                "Z", "z": begin pattern <= 24'b11101110_10100000_00000000; count <= 14; end
                // Numbers
                "0": begin pattern <= 24'b11101110_11101110_11100000; count <= 22; end
                "1": begin pattern <= 24'b10111011_10111011_10000000; count <= 20; end
                "2": begin pattern <= 24'b10101110_11101110_00000000; count <= 18; end
                "3": begin pattern <= 24'b10101011_10111000_00000000; count <= 16; end
                "4": begin pattern <= 24'b10101010_11100000_00000000; count <= 14; end
                "5": begin pattern <= 24'b10101010_10000000_00000000; count <= 12; end
                "6": begin pattern <= 24'b11101010_10100000_00000000; count <= 14; end
                "7": begin pattern <= 24'b11101110_10101000_00000000; count <= 16; end
                "8": begin pattern <= 24'b11101110_11101010_00000000; count <= 18; end
                "9": begin pattern <= 24'b11101110_11101110_10000000; count <= 20; end
                // Custom Protocol Additions
                "-": begin pattern <= 24'b11101010_10101110_00000000; count <= 18; end 
                ".": begin pattern <= 24'b10111010_11101011_10000000; count <= 20; end 
                "?": begin pattern <= 24'b10101110_11101010_00000000; count <= 18; end 
                // THE FIX: 4 Dashes acting as the Spacebar identifier (15 ticks total)
                " ": begin pattern <= 24'b11101110_11101110_00000000; count <= 15; end  
                default: begin morse_busy <= 0; end
            endcase
        end
        else if (morse_busy) begin
            if (timer == UNIT) begin
                timer <= 0;
                pattern <= pattern << 1;
                count <= count - 1;
                if (count == 1) morse_busy <= 0;
            end else timer <= timer + 1;
        end
    end

    assign tx_led = morse_busy ? pattern[23] : 1'b0;
endmodule
