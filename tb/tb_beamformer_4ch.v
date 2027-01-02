`timescale 1ns/1ps

module tb_beamformer_4ch;

    reg               clk, rst_n, in_valid;
    reg         [3:0] phase_idx_0, phase_idx_1, phase_idx_2, phase_idx_3;
    reg  signed [7:0] in_i_0, in_q_0, in_i_1, in_q_1;
    reg  signed [7:0] in_i_2, in_q_2, in_i_3, in_q_3;
    wire              out_valid;
    wire signed [9:0] beam_out_i, beam_out_q;

    beamformer_4ch_top uut (
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .phase_idx_0(phase_idx_0), .phase_idx_1(phase_idx_1),
        .phase_idx_2(phase_idx_2), .phase_idx_3(phase_idx_3),
        .in_i_0(in_i_0), .in_q_0(in_q_0),
        .in_i_1(in_i_1), .in_q_1(in_q_1),
        .in_i_2(in_i_2), .in_q_2(in_q_2),
        .in_i_3(in_i_3), .in_q_3(in_q_3),
        .out_valid(out_valid),
        .beam_out_i(beam_out_i),
        .beam_out_q(beam_out_q)
    );

    always #5 clk = ~clk;

    integer pass_cnt = 0;
    integer fail_cnt = 0;

    task check_beam;
        input [3:0]        p0, p1, p2, p3;
        input signed [7:0] i0, q0, i1, q1, i2, q2, i3, q3;
        input signed [9:0] exp_i, exp_q;
        begin
            @(negedge clk);
            in_valid    = 1'b1;
            phase_idx_0 = p0; phase_idx_1 = p1; phase_idx_2 = p2; phase_idx_3 = p3;
            in_i_0 = i0; in_q_0 = q0;
            in_i_1 = i1; in_q_1 = q1;
            in_i_2 = i2; in_q_2 = q2;
            in_i_3 = i3; in_q_3 = q3;

            @(negedge clk);
            in_valid = 1'b0;

            // 4-cycle latency를 클록 수 안 세고 자동 대기
            while (!out_valid) @(negedge clk);

            if (beam_out_i === exp_i && beam_out_q === exp_q) begin
                pass_cnt = pass_cnt + 1;
                $display("[PASS] beam_out=(%4d, %4d) | exp=(%4d, %4d)",
                         beam_out_i, beam_out_q, exp_i, exp_q);
            end else begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] beam_out=(%4d, %4d) != exp=(%4d, %4d)",
                         beam_out_i, beam_out_q, exp_i, exp_q);
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_beamformer_4ch);

        clk = 0; rst_n = 0; in_valid = 0;
        phase_idx_0 = 0; phase_idx_1 = 0; phase_idx_2 = 0; phase_idx_3 = 0;
        in_i_0 = 0; in_q_0 = 0; in_i_1 = 0; in_q_1 = 0;
        in_i_2 = 0; in_q_2 = 0; in_i_3 = 0; in_q_3 = 0;
        #15 rst_n = 1;

        // Test 1: Broadside 보강 간섭 (4채널 동위상 합산 -> 4배 증폭)
        $display("=== Test 1: Broadside Constructive Combining (4x Gain) ===");
        check_beam(4'd0, 4'd0, 4'd0, 4'd0,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   10'sd396, 10'sd0);

        // Test 2: ULA 안테나 위상 정렬 (0, 45, 90, 135도 도착 신호에 역위상 보상)
        $display("=== Test 2: ULA Phase Alignment (0, -45, -90, -135 deg) ===");
        check_beam(4'd0, 4'd14, 4'd12, 4'd10,
                   8'sd100, 8'sd0,   8'sd70, 8'sd70,
                   8'sd0,   8'sd100, -8'sd70, 8'sd70,
                   10'sd394, 10'sd0);

        // Test 3: 상쇄 간섭 / Nulling (0, 180, 90, 270도 -> 0으로 완전 상쇄)
        $display("=== Test 3: Destructive Interference (Nulling -> 0, 0) ===");
        check_beam(4'd0, 4'd8, 4'd4, 4'd12,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   10'sd0, 10'sd0);

        // Test 4: +45도 방향 빔 조향 (4채널 모두 45도 회전 후 합산)
        $display("=== Test 4: +45 deg Complex Beam Steering ===");
        check_beam(4'd2, 4'd2, 4'd2, 4'd2,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   8'sd100, 8'sd0,  8'sd100, 8'sd0,
                   10'sd280, 10'sd280);

        // Test 5: 최대 양수 포화 경계값 (+127 x 4 = +508, 10-bit 오버플로우 없음)
        $display("=== Test 5: 4-Channel Positive Saturation Boundary (+508) ===");
        check_beam(4'd2, 4'd2, 4'd2, 4'd2,
                   8'sd100, 8'sd100,  8'sd100, 8'sd100,
                   8'sd100, 8'sd100,  8'sd100, 8'sd100,
                   10'sd0, 10'sd508);

        // Test 6: 최대 음수 포화 경계값 (-128 x 4 = -512, 10-bit 최솟값 경계)
        $display("=== Test 6: 4-Channel Negative Saturation Boundary (-512) ===");
        check_beam(4'd2, 4'd2, 4'd2, 4'd2,
                   -8'sd100, -8'sd100, -8'sd100, -8'sd100,
                   -8'sd100, -8'sd100, -8'sd100, -8'sd100,
                   10'sd0, -10'sd512);

        $display("\n========================================");
        $display("TOTAL=%0d | PASS=%0d | FAIL=%0d", pass_cnt + fail_cnt, pass_cnt, fail_cnt);
        if (fail_cnt == 0) $display("RESULT: ALL 4-CH BEAMFORMER TESTS PASSED!");
        else               $display("RESULT: TEST FAILED!");
        $display("========================================");

        #20 $finish;
    end

endmodule
