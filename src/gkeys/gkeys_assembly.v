// ===========================================================================
// gkeys_assembly — сборка GKeys для записи в таблицу.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
//
// Роль модуля:
//   * принимает поля ключа по en/intype/inbyte:
//       intype 0..3 — байты out0..out3;
//       intype 4    — длина ключа len-1 (младшие 2 бита inbyte) -> outL;
//       intype 5..7 — игнорируются;
//   * по стробу done фиксирует результат в выходных регистрах (с учётом
//     en того же такта), обнуляет неиспользуемые байты по длине, выдаёт
//     на следующем такте импульс wr и адрес таблицы
//     out_addr = {2'b00, key_idx[5:0]};
//   * ведёт внутренний счётчик ключей key_idx (0..63, сброс по rst;
//     после 63 адрес заворачивается в 0 — до 64 ключей на таблицу).
//
// Автономный модуль; в gkeys_top управляется gkeys_fsm.
// ===========================================================================
module gkeys_assembly (
    input  wire        clk,
    input  wire        rst,
    input  wire        clr,

    input  wire        en,
    input  wire        done,
    input  wire [7:0]  inbyte,
    input  wire [2:0]  intype,

    output wire [1:0]  outL,
    output wire [7:0]  out0,
    output wire [7:0]  out1,
    output wire [7:0]  out2,
    output wire [7:0]  out3,
    output wire        wr,
    output wire [7:0]  out_addr
);

    // Рабочие регистры текущего ключа.
    reg [7:0]  b0;
    reg [7:0]  b1;
    reg [7:0]  b2;
    reg [7:0]  b3;
    reg [1:0]  len_w;

    // Выходные регистры собранного ключа.
    reg [1:0]  outL_q;
    reg [7:0]  out0_q;
    reg [7:0]  out1_q;
    reg [7:0]  out2_q;
    reg [7:0]  out3_q;
    reg        wr_q;
    reg [5:0]  key_idx;
    reg [7:0]  out_addr_q;

    // Значения рабочих регистров с учётом en текущего такта.
    wire [7:0] fin_b0  = (en && (intype == 3'd0)) ? inbyte : b0;
    wire [7:0] fin_b1  = (en && (intype == 3'd1)) ? inbyte : b1;
    wire [7:0] fin_b2  = (en && (intype == 3'd2)) ? inbyte : b2;
    wire [7:0] fin_b3  = (en && (intype == 3'd3)) ? inbyte : b3;
    wire [1:0] fin_len = (en && (intype == 3'd4)) ? inbyte[1:0] : len_w;

    assign outL     = outL_q;
    assign out0     = out0_q;
    assign out1     = out1_q;
    assign out2     = out2_q;
    assign out3     = out3_q;
    assign wr       = wr_q;
    assign out_addr = out_addr_q;

    always @(posedge clk) begin
        if (rst || clr) begin
            b0         <= 8'd0;
            b1         <= 8'd0;
            b2         <= 8'd0;
            b3         <= 8'd0;
            len_w      <= 2'd0;
            outL_q     <= 2'd0;
            out0_q     <= 8'd0;
            out1_q     <= 8'd0;
            out2_q     <= 8'd0;
            out3_q     <= 8'd0;
            wr_q       <= 1'b0;
            key_idx    <= 6'd0;
            out_addr_q <= 8'd0;
        end else if (done) begin
            // Завершение ключа: фиксация результата с учётом en этого такта
            // и маскирование неиспользуемых байт нулями.
            outL_q <= fin_len;
            case (fin_len)
                2'd0: begin
                    out0_q <= fin_b0;
                    out1_q <= 8'd0;
                    out2_q <= 8'd0;
                    out3_q <= 8'd0;
                end
                2'd1: begin
                    out0_q <= fin_b0;
                    out1_q <= fin_b1;
                    out2_q <= 8'd0;
                    out3_q <= 8'd0;
                end
                2'd2: begin
                    out0_q <= fin_b0;
                    out1_q <= fin_b1;
                    out2_q <= fin_b2;
                    out3_q <= 8'd0;
                end
                default: begin
                    out0_q <= fin_b0;
                    out1_q <= fin_b1;
                    out2_q <= fin_b2;
                    out3_q <= fin_b3;
                end
            endcase
            wr_q       <= 1'b1;
            out_addr_q <= {2'b00, key_idx};
            key_idx    <= key_idx + 6'd1;

            // Рабочие регистры готовятся к следующему ключу.
            b0    <= 8'd0;
            b1    <= 8'd0;
            b2    <= 8'd0;
            b3    <= 8'd0;
            len_w <= 2'd0;
        end else begin
            wr_q <= 1'b0;
            if (en) begin
                case (intype)
                    3'd0: b0 <= inbyte;
                    3'd1: b1 <= inbyte;
                    3'd2: b2 <= inbyte;
                    3'd3: b3 <= inbyte;
                    3'd4: len_w <= inbyte[1:0];
                    default: ;
                endcase
            end
        end
    end

endmodule
