`timescale 1ns / 1ps

module top_fsm_moore(
    input clk,            // Clock internal board 100MHz
    input reset,          // Tombol Reset (BTNC)
    input btn_clk,        // Tombol Clock Manual (BTNU)
    input w,              // Sakelar Input W (SW0)
    output y,             // Output LED (LED0)
    output reg [6:0] seg, // 7-Segment Cathodes (A-G)
    output reg [7:0] an   // 7-Segment Anodes
    );

    // ==========================================
    // 1. Pembangkit Detak Jantung (Manual Clock)
    // ==========================================
    reg [19:0] debounce_count;
    reg btn_state, btn_prev;
    wire manual_tick;

    always @(posedge clk) begin
        if (reset) begin
            debounce_count <= 0;
            btn_state <= 0;
            btn_prev <= 0;
        end else begin
            btn_prev <= btn_state;
            if (btn_clk == 1'b1) begin
                if (debounce_count == 20'hFFFFF) btn_state <= 1;
                else debounce_count <= debounce_count + 1;
            end else begin
                debounce_count <= 0;
                btn_state <= 0;
            end
        end
    end
    
    assign manual_tick = (btn_state == 1'b1 && btn_prev == 1'b0);

    // ==========================================
    // 2. Logika FSM Moore (Sistem Konveyor)
    // ==========================================
    reg [1:0] current_state, next_state;
    
    always @(posedge clk) begin
        if (reset)
            current_state <= 2'b00;
        else if (manual_tick)
            current_state <= next_state;
    end

    always @(*) begin
        case(current_state)
            2'b00: next_state = (w) ? 2'b01 : 2'b00;
            2'b01: next_state = (w) ? 2'b11 : 2'b00;
            2'b11: next_state = (w) ? 2'b11 : 2'b10;
            2'b10: next_state = (w) ? 2'b11 : 2'b00;
            default: next_state = 2'b00;
        endcase
    end

    assign y = (current_state == 2'b11) ? 1'b1 : 1'b0;

    // ==========================================
    // 3. Kontrol 7-Segment (Multiplexing)
    // ==========================================
    reg [16:0] refresh_counter;
    wire [2:0] digit_select;
    
    always @(posedge clk) begin
        refresh_counter <= refresh_counter + 1;
    end
    assign digit_select = refresh_counter[16:14];

    always @(*) begin
        an = 8'b11111111; 
        case(digit_select)
            // Digit 7 (Kiri): Huruf 'w' (U)
            3'b111: begin an = 8'b01111111; seg = 7'b1000001; end
            
            // Digit 6: Nilai W
            3'b110: begin an = 8'b10111111; seg = (w) ? 7'b1111001 : 7'b1000000; end
            
            // Digit 5: Huruf 'y' (Diperbaiki)
            3'b101: begin an = 8'b11011111; seg = 7'b0010001; end
            
            // Digit 4: Nilai Y
            3'b100: begin an = 8'b11101111; seg = (y) ? 7'b1111001 : 7'b1000000; end
            
            // Digit 3: Huruf 'S' (Diperbaiki)
            3'b011: begin an = 8'b11110111; seg = 7'b0010010; end
            
            // Digit 2: Huruf 't'
            3'b010: begin an = 8'b11111011; seg = 7'b0000111; end
            
            // Digit 1: Nilai bit Q2
            3'b001: begin an = 8'b11111101; seg = (current_state[1]) ? 7'b1111001 : 7'b1000000; end
            
            // Digit 0 (Kanan): Nilai bit Q1
            3'b000: begin an = 8'b11111110; seg = (current_state[0]) ? 7'b1111001 : 7'b1000000; end
        endcase
    end

endmodule