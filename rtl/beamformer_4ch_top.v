`timescale 1ns/1ps

module beamformer_4ch_top (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              in_valid,

    // 4-Channel Phase Control Indices (4-bit each, 22.5 deg step)
    input  wire        [3:0] phase_idx_0,
    input  wire        [3:0] phase_idx_1,
    input  wire        [3:0] phase_idx_2,
    input  wire        [3:0] phase_idx_3,

    // 4-Channel Complex Baseband Inputs (Q1.7 signed)
    input  wire signed [7:0] in_i_0, in_q_0,
    input  wire signed [7:0] in_i_1, in_q_1,
    input  wire signed [7:0] in_i_2, in_q_2,
    input  wire signed [7:0] in_i_3, in_q_3,

    // Combined Beamformed Output (10-bit signed: range [-512, +511])
    output reg               out_valid,
    output reg  signed [9:0] beam_out_i,
    output reg  signed [9:0] beam_out_q
);

    // ---------------------------------------------------------
    // Stage 0~2: 4x Parallel Phase Shifters (2-cycle latency)
    // ---------------------------------------------------------
    wire              ch0_vld, ch1_vld, ch2_vld, ch3_vld;
    wire signed [7:0] ch0_i, ch0_q;
    wire signed [7:0] ch1_i, ch1_q;
    wire signed [7:0] ch2_i, ch2_q;
    wire signed [7:0] ch3_i, ch3_q;

    phase_shifter u_ps0 (
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .phase_idx(phase_idx_0), .in_i(in_i_0), .in_q(in_q_0),
        .out_valid(ch0_vld), .out_i(ch0_i), .out_q(ch0_q)
    );

    phase_shifter u_ps1 (
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .phase_idx(phase_idx_1), .in_i(in_i_1), .in_q(in_q_1),
        .out_valid(ch1_vld), .out_i(ch1_i), .out_q(ch1_q)
    );

    phase_shifter u_ps2 (
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .phase_idx(phase_idx_2), .in_i(in_i_2), .in_q(in_q_2),
        .out_valid(ch2_vld), .out_i(ch2_i), .out_q(ch2_q)
    );

    phase_shifter u_ps3 (
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .phase_idx(phase_idx_3), .in_i(in_i_3), .in_q(in_q_3),
        .out_valid(ch3_vld), .out_i(ch3_i), .out_q(ch3_q)
    );

    wire ps_valid = ch0_vld & ch1_vld & ch2_vld & ch3_vld;

    // ---------------------------------------------------------
    // Stage 3: Adder Tree Level 1 (Pairwise 9-bit Sum)
    // ---------------------------------------------------------
    reg              vld_s3;
    reg signed [8:0] sum01_i, sum23_i;
    reg signed [8:0] sum01_q, sum23_q;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vld_s3  <= 1'b0;
            sum01_i <= 9'sd0;
            sum23_i <= 9'sd0;
            sum01_q <= 9'sd0;
            sum23_q <= 9'sd0;
        end else begin
            vld_s3 <= ps_valid;
            if (ps_valid) begin
                sum01_i <= ch0_i + ch1_i;
                sum23_i <= ch2_i + ch3_i;
                sum01_q <= ch0_q + ch1_q;
                sum23_q <= ch2_q + ch3_q;
            end else begin
                sum01_i <= 9'sd0;
                sum23_i <= 9'sd0;
                sum01_q <= 9'sd0;
                sum23_q <= 9'sd0;
            end
        end
    end

    // ---------------------------------------------------------
    // Stage 4: Adder Tree Level 2 (Final 10-bit Beam Output)
    // ---------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_valid  <= 1'b0;
            beam_out_i <= 10'sd0;
            beam_out_q <= 10'sd0;
        end else begin
            out_valid <= vld_s3;
            if (vld_s3) begin
                beam_out_i <= sum01_i + sum23_i;
                beam_out_q <= sum01_q + sum23_q;
            end else begin
                beam_out_i <= 10'sd0;
                beam_out_q <= 10'sd0;
            end
        end
    end

endmodule
