// ===========================================================================
// gkeys_dbuff — буфер входных данных GKeys и извлечение битов.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
//
// Роль модуля:
//   * читает поток из внешней DPORT_RAM_512x16 через порт B
//     (синхронное чтение, латентность 1 такт);
//   * извлекает 16-битный заголовок key_count_m1 и формирует keyscnt:
//     1..64 — допустимое значение, 8'hFF — вне диапазона, 0 — не готово;
//   * хранит 32-битное битовое окно {datacur, datanxt} и выдаёт
//     databyte[7:0] — 8 очередных бит MSB-first, начиная с bitptr;
//     выход databyte регистрируется с предвычислением следующей позиции
//     по заранее рассчитанной базе shift_base_q = 23 - bitptr,
//     разрывая комбинационный путь к gkeys_fsm;
//   * по skip_bits_en сдвигает курсор на N = skip_bits_cnt + 1 бит (1..8),
//     при переходе через границу 16 бит сдвигает окно и подставляет
//     заранее прочитанное слово RAM.
//
// Предзагрузка:
//   * после rst читаются слова 0 (заголовок), 1 (datacur), 2 (datanxt);
//     одновременно с захватом слова 2 запрашивается слово 3;
//   * далее rdata_b RAM удерживает предзагруженное слово (re_b=0), пока
//     не потребуется переход через 16 бит;
//   * после перехода запрашивается следующее слово; до следующего
//     возможного перехода остаётся не менее двух тактов, поэтому
//     поддерживается непрерывный сдвиг до 8 бит/такт.
//
// Конец RAM:
//   * адрес чтения ведётся 10-битным счётчиком; при попытке чтения по
//     адресу >= 512 запрос не выдаётся, а в окно подставляется 16'h0000
//     (заворот 511 -> 0 не выполняется).
// ===========================================================================
module gkeys_dbuff (
    input  wire        clk,
    input  wire        rst,
    input  wire        clr,

    // порт B (чтение) DPORT_RAM_512x16
    output wire        re_b,
    output wire [8:0]  addr_b,
    input  wire [15:0] rdata_b,

    // данные для gkeys_fsm
    output wire [7:0]  keyscnt,
    output wire [7:0]  databyte,

    // управление от gkeys_fsm
    input  wire        skip_bits_en,
    input  wire [2:0]  skip_bits_cnt
);

    // Состояния инициализации.
    localparam [2:0] ST_HDR_REQ  = 3'd0; // запрос слова 0
    localparam [2:0] ST_HDR_WAIT = 3'd1; // приём заголовка, запрос слова 1
    localparam [2:0] ST_CUR_WAIT = 3'd2; // приём datacur, запрос слова 2
    localparam [2:0] ST_NXT_WAIT = 3'd3; // приём datanxt, запрос слова 3
    localparam [2:0] ST_READY    = 3'd4; // рабочий режим

    reg [2:0]  state;
    reg        ready_q;
    reg [7:0]  keyscnt_q;

    reg [15:0] datacur;
    reg [15:0] datanxt;
    reg [3:0]  bitptr;
    reg [7:0]  databyte_q;

    // Предвычисленная база сдвига: 23 - bitptr. Позволяет убрать
    // последовательные carry-цепочки +1 и вычитания из пути к databyte_q.
    reg [4:0]  shift_base_q;

    // 10-битный адрес следующего слова RAM: позволяет различить адрес 511
    // и попытку выхода за границу 512 без заворота 9-битного адреса.
    reg [9:0]  rd_next;

    // Предзагрузка в рабочем режиме.
    reg        prefetch_req_q;   // выдать чтение следующего слова
    reg        prefetch_zero_q;  // следующее слово вне RAM -> 16'h0000

    wire [31:0] window32 = {datacur, datanxt};

    // N = skip_bits_cnt + 1 (1..8). Позиция после сдвига:
    // bitptr_pc = bitptr + skip_bits_cnt (0..22); переход через 16 бит
    // соответствует bitptr + skip_bits_cnt >= 15.
    wire [3:0] skip_n    = {1'b0, skip_bits_cnt} + 4'd1;
    wire [4:0] bitptr_pc = {1'b0, bitptr} + {2'b00, skip_bits_cnt};
    wire       cross16   = bitptr_pc[4] | (&bitptr_pc[3:0]);
    wire [3:0] bitptr_next = bitptr_pc[3:0] + 4'd1;

    // Следующий databyte после сдвига: shift_base_q = 23 - bitptr,
    // сдвиг = 23 - bitptr - skip_bits_cnt = 24 - bitptr - (skip_bits_cnt+1).
    // databyte_q обновляется только при skip_bits_en в ST_READY
    // (иначе удерживается через clock enable).
    wire [4:0]  db_shift_next = shift_base_q - {2'b00, skip_bits_cnt};
    wire [31:0] db_shifted = window32 >> db_shift_next;
    wire [7:0]  databyte_next = db_shifted[7:0];

    // Новая база при сдвиге с учётом перехода через границу 16 бит.
    wire [4:0]  shift_base_step = shift_base_q - {1'b0, skip_n};
    wire [4:0]  shift_base_next = cross16 ?
                                  (shift_base_step + 5'd16) :
                                  shift_base_step;

    assign keyscnt  = ready_q ? keyscnt_q : 8'd0;
    assign databyte = ready_q ? databyte_q : 8'd0;

    // Чтение RAM: слова 0..3 на инициализации и предзагрузка в ready.
    assign re_b = !rst && !clr &&
                  ((state == ST_HDR_REQ) ||
                   (state == ST_HDR_WAIT) ||
                   (state == ST_CUR_WAIT) ||
                   (state == ST_NXT_WAIT) ||
                   ((state == ST_READY) && prefetch_req_q));
    assign addr_b = rd_next[8:0];

    // Счётчик адреса запрошенного слова RAM.
    always @(posedge clk) begin
        if (rst)
            rd_next <= 10'd0;
        else if (clr)
            rd_next <= 10'd0;
        else if (re_b)
            rd_next <= rd_next + 10'd1;
    end

    always @(posedge clk) begin
        if (rst || clr) begin
            state            <= ST_HDR_REQ;
            ready_q          <= 1'b0;
            keyscnt_q        <= 8'd0;
            datacur          <= 16'd0;
            datanxt          <= 16'd0;
            bitptr           <= 4'd0;
            databyte_q       <= 8'd0;
            shift_base_q     <= 5'd23;
            prefetch_req_q   <= 1'b0;
            prefetch_zero_q  <= 1'b0;
        end else begin
            case (state)
                ST_HDR_REQ: begin
                    state <= ST_HDR_WAIT;
                end

                ST_HDR_WAIT: begin
                    // Слово 0: key_count_m1 (big-endian, 16 бит).
                    if (|rdata_b[15:6])
                        keyscnt_q <= 8'hFF;
                    else
                        keyscnt_q <= {2'b00, rdata_b[5:0]} + 8'd1;
                    state <= ST_CUR_WAIT;
                end

                ST_CUR_WAIT: begin
                    // Слово 1: datacur.
                    datacur <= rdata_b;
                    state   <= ST_NXT_WAIT;
                end

                ST_NXT_WAIT: begin
                    // Слово 2: datanxt; слово 3 уже запрошено в этом такте.
                    datanxt      <= rdata_b;
                    ready_q      <= 1'b1;
                    state        <= ST_READY;
                    bitptr       <= 4'd0;
                    shift_base_q <= 5'd23;
                    databyte_q   <= datacur[15:8];
                end

                ST_READY: begin
                    // Запрос предзагрузки принят RAM на этом фронте.
                    if (prefetch_req_q)
                        prefetch_req_q <= 1'b0;

                    if (skip_bits_en) begin
                        databyte_q   <= databyte_next;
                        bitptr       <= bitptr_next;
                        shift_base_q <= shift_base_next;
                        if (cross16) begin
                            datacur <= datanxt;
                            datanxt <= prefetch_zero_q ? 16'h0000 : rdata_b;

                            // Следующее слово читается на следующем такте.
                            if (rd_next < 10'd512) begin
                                prefetch_req_q <= 1'b1;
                            end else begin
                                prefetch_req_q  <= 1'b0;
                                prefetch_zero_q <= 1'b1;
                            end
                        end
                    end
                end

                default: begin
                    state        <= ST_HDR_REQ;
                    ready_q      <= 1'b0;
                    shift_base_q <= 5'd23;
                end
            endcase
        end
    end

endmodule
