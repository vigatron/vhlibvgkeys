// ===========================================================================
// gkeys_top — top-модуль декодирования потока GKeys и таблицы ключей.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
//
// Состав:
//   * DPORT_RAM_512x16 u_ram_stream — входной поток GKeys (16-битные слова,
//     big-endian; слово 0 — заголовок key_count_m1); внешний доступ — порт A;
//   * gkeys_dbuff u_dbuff — заголовок key_count и 8-битное окно битстрима;
//   * gkeys_fsm u_fsm — FSM разбора типов/полей/ошибок/статусов;
//   * gkeys_assembly u_asm — сборка байтов ключа и адреса таблицы;
//   * DPORT_RAM_256x36 u_ram_table — таблица ключей 256 x 36; запись от
//     gkeys_assembly (порт A), внешнее чтение — порт B.
// ===========================================================================
module gkeys_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        clr,

    // порт A входной RAM потока DPORT_RAM_512x16 (запись)
    input  wire        we_a,
    input  wire [8:0]  addr_a,
    input  wire [15:0] wdata_a,

    // статус
    output wire        busy,
    output wire        done,
    output wire        error,
    output wire [1:0]  err_code,

    // порт B выходной таблицы DPORT_RAM_256x36 (чтение)
    input  wire        rd_en,
    input  wire [7:0]  rd_addr,
    output wire [35:0] rd_data
);

    // ------------------------------------------------------------------
    // Входная RAM потока и буфер окна
    // ------------------------------------------------------------------
    wire        stream_we = we_a && !rst && !clr;
    wire        buf_re;
    wire [8:0]  buf_addr;
    wire [15:0] buf_rdata;

    DPORT_RAM_512x16 u_ram_stream (
        .clk     (clk),
        .we_a    (stream_we),
        .addr_a  (addr_a),
        .wdata_a (wdata_a),
        .re_b    (buf_re),
        .addr_b  (buf_addr),
        .rdata_b (buf_rdata)
    );

    wire [7:0]  keyscnt;
    wire [7:0]  databyte;
    wire        skip_bits_en;
    wire [2:0]  skip_bits_cnt;

    gkeys_dbuff u_dbuff (
        .clk           (clk),
        .rst           (rst),
        .clr           (clr),
        .re_b          (buf_re),
        .addr_b        (buf_addr),
        .rdata_b       (buf_rdata),
        .keyscnt       (keyscnt),
        .databyte      (databyte),
        .skip_bits_en  (skip_bits_en),
        .skip_bits_cnt (skip_bits_cnt)
    );

    // ------------------------------------------------------------------
    // FSM разбора потока
    // ------------------------------------------------------------------
    wire        asm_en;
    wire [2:0]  asm_intype;
    wire [7:0]  asm_inbyte;
    wire        asm_done;
    wire        asm_wr;

    gkeys_fsm u_fsm (
        .clk           (clk),
        .rst           (rst),
        .clr           (clr),
        .keyscnt       (keyscnt),
        .databyte      (databyte),
        .skip_bits_en  (skip_bits_en),
        .skip_bits_cnt (skip_bits_cnt),
        .asm_en        (asm_en),
        .asm_intype    (asm_intype),
        .asm_inbyte    (asm_inbyte),
        .asm_done      (asm_done),
        .asm_wr        (asm_wr),
        .busy          (busy),
        .done          (done),
        .error         (error),
        .err_code      (err_code)
    );

    // ------------------------------------------------------------------
    // Сборка ключа и запись таблицы
    // ------------------------------------------------------------------
    wire [1:0]  asm_outL;
    wire [7:0]  asm_out0;
    wire [7:0]  asm_out1;
    wire [7:0]  asm_out2;
    wire [7:0]  asm_out3;
    wire [7:0]  asm_out_addr;

    gkeys_assembly u_asm (
        .clk      (clk),
        .rst      (rst),
        .clr      (clr),
        .en       (asm_en),
        .done     (asm_done),
        .inbyte   (asm_inbyte),
        .intype   (asm_intype),
        .outL     (asm_outL),
        .out0     (asm_out0),
        .out1     (asm_out1),
        .out2     (asm_out2),
        .out3     (asm_out3),
        .wr       (asm_wr),
        .out_addr (asm_out_addr)
    );

    wire        ram_we    = asm_wr;
    wire [7:0]  ram_addr  = asm_out_addr;
    wire [35:0] ram_wdata = {2'b00, asm_outL,
                             asm_out0, asm_out1, asm_out2, asm_out3};

    DPORT_RAM_256x36 u_ram_table (
        .clk     (clk),
        .we_a    (ram_we),
        .addr_a  (ram_addr),
        .wdata_a (ram_wdata),
        .re_b    (rd_en),
        .addr_b  (rd_addr),
        .rdata_b (rd_data)
    );

endmodule
