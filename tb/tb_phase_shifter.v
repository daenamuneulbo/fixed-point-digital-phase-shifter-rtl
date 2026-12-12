`timescale 1ns/1ps

module tb_phase_shifter;

    reg               clk;
    reg               rst_n;
    reg               in_valid;
    reg         [2:0] phase_idx;
    reg  signed [7:0] data_in;
    wire              out_valid;
    wire signed [7:0] out_i;
    wire signed [7:0] out_q;

    // 설계한 모듈 연결 (Instantiation)
    phase_shifter uut (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (in_valid),
        .phase_idx (phase_idx),
        .data_in   (data_in),
        .out_valid (out_valid),
        .out_i     (out_i),
        .out_q     (out_q)
    );

    // 10ns 주기(100MHz) 클록 생성
    always #5 clk = ~clk;

    integer i;

    initial begin
        // 파형 저장 설정 (EPWave용)
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_phase_shifter);

        // 초기값 및 리셋 인가
        clk       = 0;
        rst_n     = 0;
        in_valid  = 0;
        phase_idx = 0;
        data_in   = 0;

        #15 rst_n = 1; // 리셋 해제

        // 0번~7번 각도(0도~315도)까지 순서대로 테스트
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk); // 클록 하강 엣지에서 입력 변경
            in_valid  = 1;
            phase_idx = i[2:0];
            data_in   = 8'sd100; // 입력 신호 = 100

            @(posedge clk); // 클록 상승 엣지에서 회로 동작
            #1;             // 출력 안정화 대기
            $display("idx=%0d (%3d deg) | data_in=%4d -> out_i=%4d, out_q=%4d (valid=%b)",
                     phase_idx, i*45, data_in, out_i, out_q, out_valid);
        end

        @(negedge clk);
        in_valid = 0;
        #20 $finish;
    end

endmodule
