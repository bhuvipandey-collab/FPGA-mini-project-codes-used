`timescale 1ns/1ps

module traffic_controller_tb;
    reg clk, rst_n, vehicle_a, vehicle_b;
    wire road_a_red, road_a_yellow, road_a_green;
    wire road_b_red, road_b_yellow, road_b_green;
    integer errors;

    // Shortened timing values keep simulation fast.
    traffic_controller #(
        .CLK_FREQ_HZ(10),
        .GREEN_MIN_SEC(3),
        .GREEN_MAX_SEC(6),
        .YELLOW_SEC(1),
        .ALL_RED_SEC(1)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .vehicle_a(vehicle_a), .vehicle_b(vehicle_b),
        .road_a_red(road_a_red), .road_a_yellow(road_a_yellow),
        .road_a_green(road_a_green), .road_b_red(road_b_red),
        .road_b_yellow(road_b_yellow), .road_b_green(road_b_green)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task check_outputs;
        begin
            if (road_a_green && road_b_green) begin
                $display("FAIL: both roads green at %0t", $time);
                errors = errors + 1;
            end
            if (road_a_yellow && !road_b_red) begin
                $display("FAIL: unsafe Road A yellow at %0t", $time);
                errors = errors + 1;
            end
            if (road_b_yellow && !road_a_red) begin
                $display("FAIL: unsafe Road B yellow at %0t", $time);
                errors = errors + 1;
            end
        end
    endtask

    always @(negedge clk)
        if (rst_n)
            check_outputs;

    task expect_a_green;
        begin
            if (!(road_a_green && road_b_red)) begin
                $display("FAIL: expected A GREEN / B RED at %0t", $time);
                errors = errors + 1;
            end else $display("PASS: A GREEN / B RED at %0t", $time);
        end
    endtask

    task expect_a_yellow;
        begin
            if (!(road_a_yellow && road_b_red)) begin
                $display("FAIL: expected A YELLOW / B RED at %0t", $time);
                errors = errors + 1;
            end else $display("PASS: A YELLOW / B RED at %0t", $time);
        end
    endtask

    task expect_b_green;
        begin
            if (!(road_b_green && road_a_red)) begin
                $display("FAIL: expected B GREEN / A RED at %0t", $time);
                errors = errors + 1;
            end else $display("PASS: B GREEN / A RED at %0t", $time);
        end
    endtask

    task expect_b_yellow;
        begin
            if (!(road_b_yellow && road_a_red)) begin
                $display("FAIL: expected B YELLOW / A RED at %0t", $time);
                errors = errors + 1;
            end else $display("PASS: B YELLOW / A RED at %0t", $time);
        end
    endtask

    initial begin
        errors = 0;
        rst_n = 1'b0;
        vehicle_a = 1'b0;
        vehicle_b = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        expect_a_green;
        rst_n = 1'b1;

        // T1/T2: no B demand, so A remains green until maximum time.
        wait (road_a_yellow);
        #1; expect_a_yellow;
        wait (road_b_green);
        #1; expect_b_green;

        // T3: A demand makes B leave green after minimum green time.
        @(negedge clk); vehicle_a = 1'b1;
        wait (road_b_yellow);
        #1; expect_b_yellow;
        vehicle_a = 1'b0;
        wait (road_a_green);
        #1; expect_a_green;

        // T4: B demand makes A leave green after minimum green time.
        @(negedge clk); vehicle_b = 1'b1;
        wait (road_a_yellow);
        #1; expect_a_yellow;
        wait (road_b_green);
        #1; expect_b_green;

        // T5: reset during operation returns the FSM to its safe start state.
        @(negedge clk); rst_n = 1'b0;
        repeat (3) @(posedge clk);
        #1; expect_a_green;

        if (errors == 0)
            $display("\nALL TESTS PASSED");
        else
            $display("\nTESTBENCH FAILED: %0d error(s)", errors);
        $finish;
    end

    initial begin
        #20000;
        $display("FAIL: testbench timeout");
        $finish;
    end
endmodule
