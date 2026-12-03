module traffic_controller #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer GREEN_MIN_SEC = 10,
    parameter integer GREEN_MAX_SEC = 30,
    parameter integer YELLOW_SEC = 3,
    parameter integer ALL_RED_SEC = 1
)(
    input wire clk,
    input wire rst_n,
    input wire vehicle_a,
    input wire vehicle_b,
    output reg road_a_red,
    output reg road_a_yellow,
    output reg road_a_green,
    output reg road_b_red,
    output reg road_b_yellow,
    output reg road_b_green,
    output reg [2:0] rgb_a, // {Red, Green, Blue} active-low (Common Anode)
    output reg [2:0] rgb_b, // {Red, Green, Blue} active-low (Common Anode)
    output reg [6:0] seg,
    output reg [3:0] an
);

    localparam [2:0] S_A_GREEN = 3'd0;
    localparam [2:0] S_A_YELLOW = 3'd1;
    localparam [2:0] S_ALL_AB = 3'd2;
    localparam [2:0] S_B_GREEN = 3'd3;
    localparam [2:0] S_B_YELLOW = 3'd4;
    localparam [2:0] S_ALL_BA = 3'd5;

    localparam [31:0] GREEN_MIN_TICKS = CLK_FREQ_HZ * GREEN_MIN_SEC;
    localparam [31:0] GREEN_MAX_TICKS = CLK_FREQ_HZ * GREEN_MAX_SEC;
    localparam [31:0] YELLOW_TICKS = CLK_FREQ_HZ * YELLOW_SEC;
    localparam [31:0] ALL_RED_TICKS = CLK_FREQ_HZ * ALL_RED_SEC;

    reg [1:0] reset_sync;
    wire rst_int_n = reset_sync[1];

    reg vehicle_a_meta, vehicle_a_sync;
    reg vehicle_b_meta, vehicle_b_sync;
    reg [2:0] state;
    reg [31:0] timer_count;

    reg [31:0] one_sec_cnt;
    reg [5:0] elapsed_sec;
    reg [5:0] red_rem_sec;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            reset_sync <= 2'b00;
        else
            reset_sync <= {reset_sync[0], 1'b1};
    end

    always @(posedge clk or negedge rst_int_n) begin
        if (!rst_int_n) begin
            vehicle_a_meta <= 1'b0;
            vehicle_a_sync <= 1'b0;
            vehicle_b_meta <= 1'b0;
            vehicle_b_sync <= 1'b0;
        end else begin
            vehicle_a_meta <= vehicle_a;
            vehicle_a_sync <= vehicle_a_meta;
            vehicle_b_meta <= vehicle_b;
            vehicle_b_sync <= vehicle_b_meta;
        end
    end

    always @(posedge clk or negedge rst_int_n) begin
        if (!rst_int_n) begin
            state <= S_A_GREEN;
            timer_count <= 32'd0;
            one_sec_cnt <= 32'd0;
            elapsed_sec <= 6'd0;
        end else begin
            case (state)
                S_A_GREEN: begin
                    if ((timer_count >= GREEN_MAX_TICKS - 1) ||
                        ((timer_count >= GREEN_MIN_TICKS - 1) && vehicle_b_sync)) begin
                        state <= S_A_YELLOW;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                S_A_YELLOW: begin
                    if (timer_count >= YELLOW_TICKS - 1) begin
                        state <= S_ALL_AB;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                S_ALL_AB: begin
                    if (timer_count >= ALL_RED_TICKS - 1) begin
                        state <= S_B_GREEN;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                S_B_GREEN: begin
                    if ((timer_count >= GREEN_MAX_TICKS - 1) ||
                        ((timer_count >= GREEN_MIN_TICKS - 1) && vehicle_a_sync)) begin
                        state <= S_B_YELLOW;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                S_B_YELLOW: begin
                    if (timer_count >= YELLOW_TICKS - 1) begin
                        state <= S_ALL_BA;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                S_ALL_BA: begin
                    if (timer_count >= ALL_RED_TICKS - 1) begin
                        state <= S_A_GREEN;
                        timer_count <= 32'd0;
                        one_sec_cnt <= 32'd0;
                        elapsed_sec <= 6'd0;
                    end else begin
                        timer_count <= timer_count + 1'b1;
                        if (one_sec_cnt >= CLK_FREQ_HZ - 1) begin
                            one_sec_cnt <= 32'd0;
                            elapsed_sec <= elapsed_sec + 1'b1;
                        end else begin
                            one_sec_cnt <= one_sec_cnt + 1'b1;
                        end
                    end
                end
                default: begin
                    state <= S_A_GREEN;
                    timer_count <= 32'd0;
                    one_sec_cnt <= 32'd0;
                    elapsed_sec <= 6'd0;
                end
            endcase
        end
    end

    wire [5:0] green_target = (state == S_A_GREEN)
        ? (vehicle_b_sync ? GREEN_MIN_SEC[5:0] : GREEN_MAX_SEC[5:0])
        : (vehicle_a_sync ? GREEN_MIN_SEC[5:0] : GREEN_MAX_SEC[5:0]);

    always @(*) begin
        case (state)
            S_A_GREEN, S_B_GREEN: begin
                if (elapsed_sec < green_target)
                    red_rem_sec = (green_target - elapsed_sec) + YELLOW_SEC[5:0] + ALL_RED_SEC[5:0];
                else
                    red_rem_sec = YELLOW_SEC[5:0] + ALL_RED_SEC[5:0];
            end
            S_A_YELLOW, S_B_YELLOW: begin
                if (elapsed_sec < YELLOW_SEC[5:0])
                    red_rem_sec = (YELLOW_SEC[5:0] - elapsed_sec) + ALL_RED_SEC[5:0];
                else
                    red_rem_sec = ALL_RED_SEC[5:0];
            end
            S_ALL_AB, S_ALL_BA: begin
                if (elapsed_sec < ALL_RED_SEC[5:0])
                    red_rem_sec = ALL_RED_SEC[5:0] - elapsed_sec;
                else
                    red_rem_sec = 6'd0;
            end
            default: red_rem_sec = 6'd0;
        endcase
    end

    reg [16:0] refresh_cnt;
    always @(posedge clk or negedge rst_int_n) begin
        if (!rst_int_n)
            refresh_cnt <= 17'd0;
        else
            refresh_cnt <= refresh_cnt + 1'b1;
    end

    wire [1:0] digit_sel = refresh_cnt[16:15];
    reg [3:0] char_code;

    wire [3:0] tens = (red_rem_sec >= 6'd30) ? 4'd3 :
                      (red_rem_sec >= 6'd20) ? 4'd2 :
                      (red_rem_sec >= 6'd10) ? 4'd1 : 4'd0;
    wire [3:0] ones = red_rem_sec - (tens * 6'd10);

    wire is_road_a_red = (state == S_B_GREEN) || (state == S_B_YELLOW) || (state == S_ALL_BA);

    always @(*) begin
        case (digit_sel)
            2'b00: begin
                an = 4'b1110;
                char_code = is_road_a_red ? 4'hA : 4'hB;
            end
            2'b01: begin
                an = 4'b1101;
                char_code = 4'hF;
            end
            2'b10: begin
                an = 4'b1011;
                char_code = tens;
            end
            2'b11: begin
                an = 4'b0111;
                char_code = ones;
            end
        endcase
    end

    always @(*) begin
        case (char_code)
            4'd0: seg = 7'b0000001;
            4'd1: seg = 7'b1001111;
            4'd2: seg = 7'b0010010;
            4'd3: seg = 7'b0000110;
            4'd4: seg = 7'b1001100;
            4'd5: seg = 7'b0100100;
            4'd6: seg = 7'b0100000;
            4'd7: seg = 7'b0001111;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0000100;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b1100000;
            4'hF: seg = 7'b1111110;
            default: seg = 7'b1111111;
        endcase
    end

    // Active-Low Common Anode RGB Colors: {Red, Green, Blue} (0 = ON, 1 = OFF)
    localparam [2:0] RGB_RED = 3'b011; // Red ON
    localparam [2:0] RGB_YELLOW = 3'b001; // Red + Green ON = Yellow
    localparam [2:0] RGB_GREEN = 3'b101; // Green ON

    always @(*) begin
        road_a_red = 1'b1;
        road_a_yellow = 1'b0;
        road_a_green = 1'b0;
        road_b_red = 1'b1;
        road_b_yellow = 1'b0;
        road_b_green = 1'b0;
        rgb_a = RGB_RED;
        rgb_b = RGB_RED;

        case (state)
            S_A_GREEN: begin
                road_a_red = 1'b0;
                road_a_green = 1'b1;
                rgb_a = RGB_GREEN;
                rgb_b = RGB_RED;
            end
            S_A_YELLOW: begin
                road_a_red = 1'b0;
                road_a_yellow = 1'b1;
                rgb_a = RGB_YELLOW;
                rgb_b = RGB_RED;
            end
            S_ALL_AB: begin
                road_a_red = 1'b1;
                road_b_red = 1'b1;
                rgb_a = RGB_RED;
                rgb_b = RGB_RED;
            end
            S_B_GREEN: begin
                road_b_red = 1'b0;
                road_b_green = 1'b1;
                rgb_a = RGB_RED;
                rgb_b = RGB_GREEN;
            end
            S_B_YELLOW: begin
                road_b_red = 1'b0;
                road_b_yellow = 1'b1;
                rgb_a = RGB_RED;
                rgb_b = RGB_YELLOW;
            end
            S_ALL_BA: begin
                road_a_red = 1'b1;
                road_b_red = 1'b1;
                rgb_a = RGB_RED;
                rgb_b = RGB_RED;
            end
            default: begin
                road_a_red = 1'b1;
                road_b_red = 1'b1;
                rgb_a = RGB_RED;
                rgb_b = RGB_RED;
            end
        endcase
    end
endmodule
