// ===========================================================================
// gkeys_fsm — автомат разбора битового потока GKeys.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
//
// Роль модуля:
//   * получает от gkeys_dbuff число ключей keyscnt и 8-битное окно
//     databyte (очередной бит — databyte[7]);
//   * управляет сдвигом окна через зарегистрированные
//     skip_bits_en/skip_bits_cnt (N = skip_bits_cnt + 1, 1..8 бит);
//   * разбирает заголовок/типы/поля ключей по формату GKeys v1;
//   * проверяет ограничения v1: key_count 1..64, len 1..4;
//   * выдаёт поля ключа в gkeys_assembly (en/intype/inbyte/done) через
//     выходной pipeline-регистр (+1 такт, разрывает путь к assembly);
//   * по завершении записи последнего ключа выдаёт done;
//   * выдаёт статусы busy/done/error/err_code.
//
// Пределы реализации v1:
//   * keyscnt = 8'hFF -> ERR_KEY_COUNT;
//   * len > 4 (len_m1[5:2] != 0) -> ERR_KEY_LEN.
// ===========================================================================
module gkeys_fsm (
    input  wire        clk,
    input  wire        rst,
    input  wire        clr,

    // от gkeys_dbuff
    input  wire [7:0]  keyscnt,
    input  wire [7:0]  databyte,

    // управление сдвигом окна gkeys_dbuff
    output wire        skip_bits_en,
    output wire [2:0]  skip_bits_cnt,

    // команды сборке ключа gkeys_assembly
    output wire        asm_en,
    output wire [2:0]  asm_intype,
    output wire [7:0]  asm_inbyte,
    output wire        asm_done,
    input  wire        asm_wr,

    // статус
    output wire        busy,
    output wire        done,
    output wire        error,
    output wire [1:0]  err_code
);

    localparam [4:0] ST_IDLE        = 5'd0;
    localparam [4:0] ST_WAIT_CNT    = 5'd1;
    localparam [4:0] ST_TYP         = 5'd2;
    localparam [4:0] ST_SNG_VAL     = 5'd3;
    localparam [4:0] ST_MONO_CNT    = 5'd4;
    localparam [4:0] ST_MONO_VAL    = 5'd5;
    localparam [4:0] ST_MONO_EMIT   = 5'd6;
    localparam [4:0] ST_MULTI_RSO   = 5'd7;
    localparam [4:0] ST_MULTI_CNT   = 5'd8;
    localparam [4:0] ST_MULTI_VAL   = 5'd9;
    localparam [4:0] ST_UP_CNT      = 5'd10;
    localparam [4:0] ST_UP_FROM     = 5'd11;
    localparam [4:0] ST_UP_STEP     = 5'd12;
    localparam [4:0] ST_UP_EMIT     = 5'd13;
    localparam [4:0] ST_DRAIN       = 5'd14;
    localparam [4:0] ST_DONE        = 5'd15;
    localparam [4:0] ST_ERR         = 5'd16;

    localparam [1:0] ERR_NONE      = 2'd0;
    localparam [1:0] ERR_KEY_COUNT = 2'd1;
    localparam [1:0] ERR_KEY_LEN   = 2'd2;

    function [7:0] field_val;
        input [7:0] d;
        input [3:0] n;
        begin
            field_val = d >> (4'd8 - n);
        end
    endfunction

    reg [4:0]  state;
    reg [6:0]  keys_left;
    reg [1:0]  len_raw;
    reg [1:0]  emit_idx;
    reg [7:0]  value;
    reg [2:0]  reso_raw;
    reg [3:0]  reso;
    reg [1:0]  vidx;
    reg [7:0]  up_from;
    reg [7:0]  up_step;
    reg [7:0]  up_cur;
    reg [1:0]  up_idx;
    reg        done_q;
    reg        error_q;
    reg [1:0]  err_code_q;

    // Выходной pipeline-регистр команд gkeys_assembly.
    reg        asm_en_q;
    reg [2:0]  asm_intype_q;
    reg [7:0]  asm_inbyte_q;
    reg        asm_done_q;

    // Зарегистрированные команды сдвига окна gkeys_dbuff.
    // Загружаются с опережением при переходе в следующее состояние,
    // чтобы dbuff сдвигал окно в такте разбора текущего поля.
    reg        skip_bits_en_q;
    reg [2:0]  skip_bits_cnt_q;

    // Зарегистрированный признак CNT-состояния (MONO/MULTI/UP_CNT).
    reg        cnt_state_q;

    // Проверка len > 4 в полях CNT (6 бит в databyte[7:2]).
    wire cnt_bad = |databyte[7:4];

    // Признак ошибки длины в текущем такте: CNT-состояние помечено
    // зарегистрированным cnt_state_q, поэтому декодирование state
    // не входит в путь проверки.
    wire key_err = cnt_state_q && cnt_bad;

    // Извлечение значения поля multi разрядности reso (1..8).
    wire [7:0] multi_val = field_val(databyte, reso);

    // Признаки последнего байта/значения ключа (len_raw = len - 1).
    // Используются только внутри соответствующих состояний FSM.
    wire mono_last  = (emit_idx == len_raw);
    wire multi_last = (vidx == len_raw);
    wire up_last    = (up_idx == len_raw);

    assign busy     = (state != ST_IDLE) && (state != ST_DONE) &&
                      (state != ST_ERR);
    assign done     = done_q;
    assign error    = error_q;
    assign err_code = err_code_q;

    // ------------------------------------------------------------------
    // Управление окном gkeys_dbuff (зарегистрированные команды)
    // ------------------------------------------------------------------
    // При ошибке len в CNT-состоянии команда остаётся активной в такте
    // фиксации ошибки: dbuff может сдвинуться на само CNT-поле, но разбор
    // сразу уходит в ST_ERR, остальные поля не читаются.
    assign skip_bits_en  = skip_bits_en_q;
    assign skip_bits_cnt = skip_bits_cnt_q;

    // ------------------------------------------------------------------
    // Команды gkeys_assembly (зарегистрированы в синхронном автомате)
    // ------------------------------------------------------------------
    assign asm_en     = asm_en_q;
    assign asm_intype = asm_intype_q;
    assign asm_inbyte = asm_inbyte_q;
    assign asm_done   = asm_done_q;

    // ------------------------------------------------------------------
    // Синхронный автомат
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst || clr) begin
            state      <= (rst) ? ST_IDLE : ST_WAIT_CNT;
            keys_left  <= 7'd0;
            len_raw    <= 2'd0;
            emit_idx   <= 2'd0;
            value      <= 8'd0;
            reso_raw   <= 3'd0;
            reso       <= 4'd0;
            vidx       <= 2'd0;
            up_from    <= 8'd0;
            up_step    <= 8'd0;
            up_cur     <= 8'd0;
            up_idx     <= 2'd0;
            done_q     <= 1'b0;
            error_q    <= 1'b0;
            err_code_q <= ERR_NONE;
            asm_en_q     <= 1'b0;
            asm_intype_q <= 3'd0;
            asm_inbyte_q <= 8'd0;
            asm_done_q   <= 1'b0;
            skip_bits_en_q  <= 1'b0;
            skip_bits_cnt_q <= 3'd0;
            cnt_state_q <= 1'b0;
        end else begin
            // Значения по умолчанию: импульсы и команды без en не активны.
            done_q       <= 1'b0;
            asm_en_q     <= 1'b0;
            asm_intype_q <= 3'd0;
            asm_inbyte_q <= 8'd0;
            asm_done_q   <= 1'b0;

            if (key_err) begin
                error_q         <= 1'b1;
                err_code_q      <= ERR_KEY_LEN;
                state           <= ST_ERR;
                skip_bits_en_q  <= 1'b0;
                skip_bits_cnt_q <= 3'd0;
                cnt_state_q <= 1'b0;
            end else begin
                case (state)
                    ST_IDLE: begin
                        // ожидание clr
                    end

                    ST_WAIT_CNT: begin
                        if (keyscnt != 8'd0) begin
                            if (keyscnt == 8'hFF) begin
                                error_q         <= 1'b1;
                                err_code_q      <= ERR_KEY_COUNT;
                                state           <= ST_ERR;
                                skip_bits_en_q  <= 1'b0;
                                skip_bits_cnt_q <= 3'd0;
                                cnt_state_q <= 1'b0;
                            end else begin
                                keys_left       <= keyscnt[6:0];
                                state           <= ST_TYP;
                                skip_bits_en_q  <= 1'b1;
                                skip_bits_cnt_q <= 3'd1; // 2 бита
                                cnt_state_q <= 1'b0;
                            end
                        end
                    end

                    ST_TYP: begin
                        skip_bits_en_q  <= 1'b1;
                        cnt_state_q <= 1'b0;
                        case (databyte[7:6])
                            2'b00: begin
                                state           <= ST_SNG_VAL;
                                skip_bits_cnt_q <= 3'd7; // 8 бит
                            end
                            2'b01: begin
                                state           <= ST_MONO_CNT;
                                skip_bits_cnt_q <= 3'd5; // 6 бит
                                cnt_state_q <= 1'b1;
                            end
                            2'b10: begin
                                state           <= ST_MULTI_RSO;
                                skip_bits_cnt_q <= 3'd2; // 3 бита
                            end
                            default: begin
                                state           <= ST_UP_CNT;
                                skip_bits_cnt_q <= 3'd5; // 6 бит
                                cnt_state_q <= 1'b1;
                            end
                        endcase
                    end

                    ST_SNG_VAL: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= 3'd0;
                        asm_inbyte_q <= databyte;
                        asm_done_q   <= 1'b1;
                        if (keys_left == 7'd1) begin
                            keys_left       <= 7'd0;
                            state           <= ST_DRAIN;
                            skip_bits_en_q  <= 1'b0;
                            skip_bits_cnt_q <= 3'd0;
                            cnt_state_q <= 1'b0;
                        end else begin
                            keys_left       <= keys_left - 7'd1;
                            state           <= ST_TYP;
                            skip_bits_en_q  <= 1'b1;
                            skip_bits_cnt_q <= 3'd1; // 2 бита
                            cnt_state_q <= 1'b0;
                        end
                    end

                    ST_MONO_CNT: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= 3'd4;
                        asm_inbyte_q <= {6'd0, databyte[3:2]};
                        len_raw      <= databyte[3:2];
                        state        <= ST_MONO_VAL;
                        skip_bits_en_q  <= 1'b1;
                        skip_bits_cnt_q <= 3'd7; // 8 бит
                        cnt_state_q <= 1'b0;
                    end

                    ST_MONO_VAL: begin
                        value           <= databyte;
                        emit_idx        <= 2'd0;
                        state           <= ST_MONO_EMIT;
                        skip_bits_en_q  <= 1'b0;
                        skip_bits_cnt_q <= 3'd0;
                        cnt_state_q <= 1'b0;
                    end

                    ST_MONO_EMIT: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= {1'b0, emit_idx};
                        asm_inbyte_q <= value;
                        asm_done_q   <= mono_last;
                        if (mono_last) begin
                            emit_idx <= 2'd0;
                            if (keys_left == 7'd1) begin
                                keys_left       <= 7'd0;
                                state           <= ST_DRAIN;
                                skip_bits_en_q  <= 1'b0;
                                skip_bits_cnt_q <= 3'd0;
                                cnt_state_q <= 1'b0;
                            end else begin
                                keys_left       <= keys_left - 7'd1;
                                state           <= ST_TYP;
                                skip_bits_en_q  <= 1'b1;
                                skip_bits_cnt_q <= 3'd1; // 2 бита
                                cnt_state_q <= 1'b0;
                            end
                        end else begin
                            emit_idx <= emit_idx + 2'd1;
                        end
                    end

                    ST_MULTI_RSO: begin
                        reso_raw        <= databyte[7:5];
                        reso            <= {1'b0, databyte[7:5]} + 4'd1;
                        state           <= ST_MULTI_CNT;
                        skip_bits_en_q  <= 1'b1;
                        skip_bits_cnt_q <= 3'd5; // 6 бит
                        cnt_state_q <= 1'b1;
                    end

                    ST_MULTI_CNT: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= 3'd4;
                        asm_inbyte_q <= {6'd0, databyte[3:2]};
                        len_raw      <= databyte[3:2];
                        vidx         <= 2'd0;
                        state        <= ST_MULTI_VAL;
                        skip_bits_en_q  <= 1'b1;
                        skip_bits_cnt_q <= reso_raw; // N = reso
                        cnt_state_q <= 1'b0;
                    end

                    ST_MULTI_VAL: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= {1'b0, vidx};
                        asm_inbyte_q <= multi_val;
                        asm_done_q   <= multi_last;
                        if (multi_last) begin
                            vidx <= 2'd0;
                            if (keys_left == 7'd1) begin
                                keys_left       <= 7'd0;
                                state           <= ST_DRAIN;
                                skip_bits_en_q  <= 1'b0;
                                skip_bits_cnt_q <= 3'd0;
                                cnt_state_q <= 1'b0;
                            end else begin
                                keys_left       <= keys_left - 7'd1;
                                state           <= ST_TYP;
                                skip_bits_en_q  <= 1'b1;
                                skip_bits_cnt_q <= 3'd1; // 2 бита
                                cnt_state_q <= 1'b0;
                            end
                        end else begin
                            vidx <= vidx + 2'd1;
                        end
                    end

                    ST_UP_CNT: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= 3'd4;
                        asm_inbyte_q <= {6'd0, databyte[3:2]};
                        len_raw      <= databyte[3:2];
                        state        <= ST_UP_FROM;
                        skip_bits_en_q  <= 1'b1;
                        skip_bits_cnt_q <= 3'd7; // 8 бит
                        cnt_state_q <= 1'b0;
                    end

                    ST_UP_FROM: begin
                        up_from         <= databyte;
                        state           <= ST_UP_STEP;
                        skip_bits_en_q  <= 1'b1;
                        skip_bits_cnt_q <= 3'd7; // 8 бит
                        cnt_state_q <= 1'b0;
                    end

                    ST_UP_STEP: begin
                        up_step         <= databyte;
                        up_cur          <= up_from;
                        up_idx          <= 2'd0;
                        state           <= ST_UP_EMIT;
                        skip_bits_en_q  <= 1'b0;
                        skip_bits_cnt_q <= 3'd0;
                        cnt_state_q <= 1'b0;
                    end

                    ST_UP_EMIT: begin
                        asm_en_q     <= 1'b1;
                        asm_intype_q <= {1'b0, up_idx};
                        asm_inbyte_q <= up_cur;
                        asm_done_q   <= up_last;
                        if (up_last) begin
                            up_idx <= 2'd0;
                            if (keys_left == 7'd1) begin
                                keys_left       <= 7'd0;
                                state           <= ST_DRAIN;
                                skip_bits_en_q  <= 1'b0;
                                skip_bits_cnt_q <= 3'd0;
                                cnt_state_q <= 1'b0;
                            end else begin
                                keys_left       <= keys_left - 7'd1;
                                state           <= ST_TYP;
                                skip_bits_en_q  <= 1'b1;
                                skip_bits_cnt_q <= 3'd1; // 2 бита
                                cnt_state_q <= 1'b0;
                            end
                        end else begin
                            up_cur <= up_cur + up_step;
                            up_idx <= up_idx + 2'd1;
                        end
                    end

                    ST_DRAIN: begin
                        if (asm_wr) begin
                            done_q <= 1'b1;
                            state  <= ST_DONE;
                        end
                    end

                    ST_DONE: begin
                        // done снят в начале этого такта
                    end

                    ST_ERR: begin
                        // ожидание clr/rst
                    end

                    default: begin
                        state           <= ST_IDLE;
                        skip_bits_en_q  <= 1'b0;
                        skip_bits_cnt_q <= 3'd0;
                        cnt_state_q <= 1'b0;
                    end
                endcase
            end
        end
    end

endmodule
