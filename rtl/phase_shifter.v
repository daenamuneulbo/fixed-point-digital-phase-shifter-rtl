module phase_shifter (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              in_valid,
    input  wire        [2:0] phase_idx,
    input  wire signed [7:0] data_in,
    output reg               out_valid,
    output reg  signed [7:0] out_i,
    output reg  signed [7:0] out_q
);

    // 1. LUT 계수 (Q1.7 포맷: 실제 값에 128을 곱한 정수, 오버플로우 방지를 위해 ±127 대칭 제한)
    reg signed [7:0] cos_lut;
    reg signed [7:0] sin_lut;

    always @(*) begin
        case (phase_idx)
            3'b000: begin cos_lut =  8'sd127; sin_lut =  8'sd0;    end //   0 deg
            3'b001: begin cos_lut =  8'sd90;  sin_lut =  8'sd90;   end //  45 deg
            3'b010: begin cos_lut =  8'sd0;   sin_lut =  8'sd127;  end //  90 deg
            3'b011: begin cos_lut = -8'sd90;  sin_lut =  8'sd90;   end // 135 deg
            3'b100: begin cos_lut = -8'sd127; sin_lut =  8'sd0;    end // 180 deg
            3'b101: begin cos_lut = -8'sd90;  sin_lut = -8'sd90;   end // 225 deg
            3'b110: begin cos_lut =  8'sd0;   sin_lut = -8'sd127;  end // 270 deg
            3'b111: begin cos_lut =  8'sd90;  sin_lut = -8'sd90;   end // 315 deg
            default: begin cos_lut = 8'sd0;   sin_lut =  8'sd0;    end
        endcase
    end

    // 2. 고정소수점 곱셈 (8비트 x 8비트 = 16비트)
    wire signed [15:0] prod_i = data_in * cos_lut;
    wire signed [15:0] prod_q = data_in * sin_lut;

    // 3. 스케일 복원 (>>> 7) 후 클록에 맞춰 레지스터 출력
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_valid <= 1'b0;
            out_i     <= 8'sd0;
            out_q     <= 8'sd0;
        end else begin
            out_valid <= in_valid;
            if (in_valid) begin
                out_i <= prod_i[14:7]; // 산술 우측 시프트 7칸과 동일
                out_q <= prod_q[14:7];
            end else begin
                out_i <= 8'sd0;
                out_q <= 8'sd0;
            end
        end
    end

endmodule
