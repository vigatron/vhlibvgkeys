`timescale 1ns/1ps

// ===========================================================================
// gkeys_dbuff_tb — проверка буфера входных данных GKeys.
//
// Проверяется:
//   * синхронный rst, автоматическая инициализация: слово 0 (заголовок),
//     слова 1/2 (окно), предзагрузка слова 3; keyscnt=0/databyte=0 до
//     готовности; keyscnt 1..64 и 8'hFF для key_count_m1 > 63;
//   * skip_bits_en/cnt до готовности игнорируется; при skip_bits_en=0
//     курсор и databyte удерживаются, skip_bits_cnt не используется;
//   * сдвиги N=1..8 бит, непрерывный сдвиг 8 бит/такт, переходы через
//     границу 16 бит с предзагрузкой слов RAM без пузырей;
//   * последовательность адресов чтения RAM 0,1,2,... и удержание rdata_b;
//   * синхронный rst в середине потока с повторной инициализацией;
//   * конец RAM: адреса не заворачиваются 511 -> 0, после 511 идут нули.
//
// Реальные потоки проверяются отдельными тестбенчами
// tests/gkeys_dbuff/gkeys_dbuff_<example>_tb.sv (общее тело —
// gkeys_dbuff_stream_common.svh).
//
// DUT: src/gkeys/gkeys_dbuff.v, src/bram/dport_ram_512x16.v.
// TB: SystemVerilog-2012.
// ===========================================================================
module gkeys_dbuff_tb;

    logic        clk;
    logic        rst;
    logic        clr;

    wire         re_b;
    wire  [8:0]  addr_b;
    wire  [15:0] rdata_b;

    wire  [7:0]  keyscnt;
    wire  [7:0]  databyte;

    logic        skip_bits_en;
    logic [2:0]  skip_bits_cnt;

    // Порт A внешней RAM используется тестбенчем для загрузки потока.
    logic        we_a;
    logic [8:0]  addr_a;
    logic [15:0] wdata_a;

    logic [15:0] shadow [0:511];
    integer      mon_n;
    logic [8:0]  mon_addr [0:1023];

    localparam integer LOAD_WORDS = 64;

    DPORT_RAM_512x16 ram (
        .clk     (clk),
        .we_a    (we_a),
        .addr_a  (addr_a),
        .wdata_a (wdata_a),
        .re_b    (re_b),
        .addr_b  (addr_b),
        .rdata_b (rdata_b)
    );

    gkeys_dbuff dut (
        .clk           (clk),
        .rst           (rst),
        .clr           (clr),
        .re_b          (re_b),
        .addr_b        (addr_b),
        .rdata_b       (rdata_b),
        .keyscnt       (keyscnt),
        .databyte      (databyte),
        .skip_bits_en  (skip_bits_en),
        .skip_bits_cnt (skip_bits_cnt)
    );

    initial begin
        clk           = 1'b0;
        rst           = 1'b1;
        clr           = 1'b0;
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;
        we_a          = 1'b0;
        addr_a        = 9'd0;
        wdata_a       = 16'd0;
        mon_n         = 0;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/gkeys_dbuff_tb.vcd");
        $dumpvars(0, gkeys_dbuff_tb);
    end

    // Watchdog
    initial begin
        #5000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    // Журнал запросов чтения RAM по фронту clk.
    always @(posedge clk) begin
        if (rst || clr) begin
            mon_n = 0;
        end else if (re_b === 1'b1) begin
            if (mon_n < 1024)
                mon_addr[mon_n] = addr_b;
            mon_n = mon_n + 1;
        end
    end

    task automatic fail(input string msg);
        begin
            $display("[ERROR] %s", msg);
            $fatal(1, "TEST FAILED");
        end
    endtask

    function automatic [7:0] golden_databyte(input integer pos);
        integer k;
        integer g;
        integer wi;
        reg     bitv;
        begin
            for (k = 0; k < 8; k = k + 1) begin
                g  = pos + k;
                wi = 1 + (g / 16);
                if (wi < 512)
                    bitv = shadow[wi][15 - (g % 16)];
                else
                    bitv = 1'b0;
                golden_databyte[7 - k] = bitv;
            end
        end
    endfunction

    function automatic [7:0] golden_keyscnt(input [15:0] hdr);
        begin
            if (|hdr[15:6])
                golden_keyscnt = 8'hFF;
            else
                golden_keyscnt = {2'b00, hdr[5:0]} + 8'd1;
        end
    endfunction

    task automatic clear_shadow;
        integer i;
        begin
            for (i = 0; i < 512; i = i + 1)
                shadow[i] = 16'd0;
        end
    endtask

    task automatic fill_synth;
        integer i;
        begin
            clear_shadow();
            shadow[0] = 16'h0004; // key_count = 5
            for (i = 1; i < 512; i = i + 1)
                shadow[i] = 16'h9E37 + (i * 16'h1357);
        end
    endtask

    // Загрузить первые nwords слов shadow в RAM через порт A, удерживая rst.
    task automatic reset_and_program(input integer nwords);
        integer i;
        begin
            rst           = 1'b1;
            skip_bits_en  = 1'b0;
            skip_bits_cnt = 3'd0;
            we_a          = 1'b0;
            addr_a        = 9'd0;
            wdata_a       = 16'd0;
            for (i = 0; i < nwords; i = i + 1) begin
                we_a    = 1'b1;
                addr_a  = i[8:0];
                wdata_a = shadow[i];
                @(posedge clk); #1;
            end
            we_a    = 1'b0;
            addr_a  = 9'd0;
            wdata_a = 16'd0;

            // После фронтов rst=1 состояние и выходы сброшены.
            if (re_b !== 1'b0 || keyscnt !== 8'h00 ||
                databyte !== 8'h00)
                fail("reset: outputs not reset while rst=1");

            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task automatic check_read_log(input integer exp_n, input string tag);
        integer i;
        begin
            if (mon_n !== exp_n)
                fail($sformatf("%s: read count=%0d expected=%0d",
                               tag, mon_n, exp_n));
            for (i = 0; i < exp_n; i = i + 1) begin
                if (mon_addr[i] !== i[8:0])
                    fail($sformatf("%s: read[%0d] addr=%0d expected=%0d",
                                   tag, i, mon_addr[i], i[8:0]));
            end
        end
    endtask

    // Дождаться готовности буфера и проверить первые выходы.
    task automatic wait_ready(
        input [7:0] exp_keys,
        input string tag
    );
        integer guard;
        begin
            guard = 0;
            while (keyscnt === 8'h00) begin
                if (databyte !== 8'h00)
                    fail($sformatf("%s: databyte nonzero before ready", tag));
                @(posedge clk); #1;
                guard = guard + 1;
                if (guard > 30)
                    fail($sformatf("%s: timeout waiting keyscnt", tag));
            end
            if (keyscnt !== exp_keys)
                fail($sformatf("%s: keyscnt=%02x expected=%02x",
                               tag, keyscnt, exp_keys));
            if (databyte !== golden_databyte(0))
                fail($sformatf("%s: databyte[0]=%02x expected=%02x",
                               tag, databyte, golden_databyte(0)));
        end
    endtask

    // Обычный запуск: сброс, инициализация, 10 пустых тактов.
    task automatic bringup(
        input [7:0] exp_keys,
        input string tag
    );
        integer i;
        begin
            reset_and_program(LOAD_WORDS);
            wait_ready(exp_keys, tag);
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk); #1;
                if (keyscnt !== exp_keys)
                    fail($sformatf("%s: keyscnt changed during init idle", tag));
                if (databyte !== golden_databyte(0))
                    fail($sformatf("%s: databyte changed during init idle", tag));
            end
            check_read_log(4, tag);
        end
    endtask

    task automatic check_hold(
        input integer pos,
        input [7:0] exp_keys,
        input string tag
    );
        begin
            if (keyscnt !== exp_keys)
                fail($sformatf("%s: keyscnt=%02x exp=%02x",
                               tag, keyscnt, exp_keys));
            if (databyte !== golden_databyte(pos))
                fail($sformatf("%s: databyte[pos=%0d]=%02x exp=%02x",
                               tag, pos, databyte, golden_databyte(pos)));
        end
    endtask

    // Тест заголовка: загрузить слово 0 и проверить keyscnt.
    task automatic test_header(
        input [15:0] hdr,
        input [7:0]  exp_keys,
        input string tag
    );
        integer i;
        begin
            clear_shadow();
            shadow[0] = hdr;
            for (i = 1; i < 8; i = i + 1)
                shadow[i] = 16'hA55A ^ i[15:0];
            reset_and_program(8);
            wait_ready(exp_keys, tag);
            check_read_log(4, tag);
            // Данные потока валидны и после заголовка вне диапазона.
            skip_bits_en  = 1'b1;
            skip_bits_cnt = 3'd0;
            @(posedge clk); #1;
            skip_bits_en  = 1'b0;
            if (databyte !== golden_databyte(1))
                fail($sformatf("%s: databyte after 1-bit skip mismatch", tag));
        end
    endtask

    // Тест конца RAM: полный проход до слова 511 и два перехода в нули.
    task automatic run_boundary_test;
        integer i;
        integer step;
        integer pos;
        begin
            clear_shadow();
            shadow[0] = 16'h0000; // key_count = 1
            for (i = 1; i < 512; i = i + 1)
                shadow[i] = 16'h5000 + i[15:0];

            reset_and_program(512);
            wait_ready(8'd1, "boundary");
            check_read_log(4, "boundary");
            pos = 0;
            skip_bits_en  = 1'b1;
            skip_bits_cnt = 3'd7; // N=8, 1020 шагов -> 8160 бит
            for (step = 0; step < 1020; step = step + 1) begin
                @(posedge clk); #1;
                pos = pos + 8;
                if (databyte !== golden_databyte(pos))
                    fail($sformatf(
                        "boundary: step=%0d pos=%0d databyte=%02x exp=%02x",
                        step, pos, databyte, golden_databyte(pos)));
            end
            if (pos !== 8160)
                fail($sformatf("boundary: pos=%0d expected 8160", pos));
            check_read_log(512, "boundary");

            // Переход к младшему байту слова 511 и затем в нули.
            for (step = 0; step < 2; step = step + 1) begin
                @(posedge clk); #1;
                pos = pos + 8;
                if (databyte !== golden_databyte(pos))
                    fail($sformatf(
                        "boundary: tail pos=%0d databyte=%02x exp=%02x",
                        pos, databyte, golden_databyte(pos)));
            end
            if (pos !== 8176)
                fail($sformatf("boundary: tail pos=%0d expected 8176", pos));
            if (databyte !== 8'h00)
                fail("boundary: databyte after end RAM not zero");
            check_read_log(512, "boundary");

            skip_bits_en  = 1'b0;
            skip_bits_cnt = 3'd0;
            repeat (5) @(posedge clk); #1;
            check_read_log(512, "boundary");
            check_hold(pos, 8'd1, "boundary");
        end
    endtask

    integer pos;
    integer step;
    integer crossings;
    integer nbits;
    integer i;
    logic [7:0] exp_keys;

    initial begin
        // ------------------------------------------------------------------
        // T1: инициализация, игнорирование skip до готовности.
        // ------------------------------------------------------------------
        fill_synth();
        exp_keys = golden_keyscnt(shadow[0]);
        reset_and_program(LOAD_WORDS);

        // skip_bits_en=1 всё время инициализации — курсор ещё не готов.
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd7;
        wait_ready(exp_keys, "T1 init");
        check_read_log(4, "T1 init");

        // Готовность выставлена по фронту: в этом такте skip ещё не применён.
        if (databyte !== golden_databyte(0))
            fail("T1: skip applied during initialization");
        // Следующий такт применяет N=8.
        @(posedge clk); #1;
        pos = 8;
        check_hold(pos, exp_keys, "T1 first skip");
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;

        // ------------------------------------------------------------------
        // T2: простой, skip_bits_cnt игнорируется при skip_bits_en=0.
        // ------------------------------------------------------------------
        skip_bits_cnt = 3'd6;
        for (i = 0; i < 5; i = i + 1) begin
            @(posedge clk); #1;
            check_hold(pos, exp_keys, "T2 idle");
        end
        check_read_log(4, "T2 idle");
        skip_bits_cnt = 3'd0;

        // ------------------------------------------------------------------
        // T3: все ширины N=1..8, непрерывный сдвиг 8 бит/такт,
        //     переходы через 16 бит и предзагрузка без пузырей.
        // ------------------------------------------------------------------
        // Сегмент A: N=1..8 два раза подряд.
        skip_bits_en = 1'b1;
        for (step = 0; step < 16; step = step + 1) begin
            skip_bits_cnt = step % 8;
            nbits = skip_bits_cnt + 1;
            @(posedge clk); #1;
            pos = pos + nbits;
            if (databyte !== golden_databyte(pos))
                fail($sformatf(
                    "T3A: step=%0d N=%0d pos=%0d databyte=%02x exp=%02x",
                    step, nbits, pos, databyte, golden_databyte(pos)));
        end

        // Сегмент B: 20 тактов подряд N=8 (максимальная скорость).
        for (step = 0; step < 20; step = step + 1) begin
            skip_bits_cnt = 3'd7;
            @(posedge clk); #1;
            pos = pos + 8;
            if (databyte !== golden_databyte(pos))
                fail($sformatf(
                    "T3B: step=%0d pos=%0d databyte=%02x exp=%02x",
                    step, pos, databyte, golden_databyte(pos)));
        end

        // Сегмент C: смешанные ширины, включая N=8 на границах.
        for (step = 0; step < 24; step = step + 1) begin
            case (step % 12)
                0: skip_bits_cnt = 3'd6; // 7
                1: skip_bits_cnt = 3'd0; // 1
                2: skip_bits_cnt = 3'd7; // 8
                3: skip_bits_cnt = 3'd1; // 2
                4: skip_bits_cnt = 3'd7; // 8
                5: skip_bits_cnt = 3'd7; // 8
                6: skip_bits_cnt = 3'd2; // 3
                7: skip_bits_cnt = 3'd5; // 6
                8: skip_bits_cnt = 3'd4; // 5
                9: skip_bits_cnt = 3'd3; // 4
                10: skip_bits_cnt = 3'd7; // 8
                default: skip_bits_cnt = 3'd1; // 2
            endcase
            nbits = skip_bits_cnt + 1;
            @(posedge clk); #1;
            pos = pos + nbits;
            if (databyte !== golden_databyte(pos))
                fail($sformatf(
                    "T3C: step=%0d N=%0d pos=%0d databyte=%02x exp=%02x",
                    step, nbits, pos, databyte, golden_databyte(pos)));
        end
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;

        // Остаточная предзагрузка последнего перехода и проверка журнала.
        @(posedge clk); #1;
        crossings = pos / 16;
        check_read_log(4 + crossings, "T3 reads");
        repeat (5) @(posedge clk); #1;
        check_hold(pos, exp_keys, "T3 hold");
        check_read_log(4 + crossings, "T3 hold reads");

        // ------------------------------------------------------------------
        // T4: синхронный rst в середине потока и повторная инициализация.
        // ------------------------------------------------------------------
        fill_synth();
        pos = 0;
        reset_and_program(LOAD_WORDS);
        wait_ready(exp_keys, "T4 init");
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd7;
        for (step = 0; step < 10; step = step + 1) begin
            @(posedge clk); #1;
            pos = pos + 8;
            if (databyte !== golden_databyte(pos))
                fail("T4: mismatch before reset");
        end

        // rst=1 по фронту: выходы сбрасываются, чтение прекращается.
        rst           = 1'b1;
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd7;
        @(posedge clk); #1;
        if (re_b !== 1'b0 || keyscnt !== 8'h00 || databyte !== 8'h00)
            fail("T4: outputs not reset by synchronous rst");
        repeat (2) @(posedge clk); #1;
        if (re_b !== 1'b0 || keyscnt !== 8'h00 || databyte !== 8'h00)
            fail("T4: outputs changed during rst hold");
        if (mon_n !== 0)
            fail("T4: RAM reads during rst");

        // Снять rst по фронту; RAM не перезаписывалась.
        rst           = 1'b0;
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;
        wait_ready(exp_keys, "T4 reinit");
        check_read_log(4, "T4 reinit");
        pos = 0;
        check_hold(pos, exp_keys, "T4 reinit databyte");
        // Проверить, что поток читается заново тем же содержимым RAM.
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd7;
        @(posedge clk); #1;
        pos = 8;
        check_hold(pos, exp_keys, "T4 reinit skip");
        skip_bits_en  = 1'b0;

        // ------------------------------------------------------------------
        // T5: граничные значения заголовка и keyscnt.
        // ------------------------------------------------------------------
        test_header(16'h0000, 8'd1,   "T5 hdr 0");
        test_header(16'h003F, 8'd64,  "T5 hdr 63");
        test_header(16'h003E, 8'd63,  "T5 hdr 62");
        test_header(16'h0040, 8'hFF,  "T5 hdr 64");
        test_header(16'h0100, 8'hFF,  "T5 hdr 0x100");
        test_header(16'h1234, 8'hFF,  "T5 hdr 0x1234");
        test_header(16'hFFFF, 8'hFF,  "T5 hdr 0xFFFF");

        // ------------------------------------------------------------------
        // T6: конец RAM (адреса 0..511 без заворота).
        // ------------------------------------------------------------------
        run_boundary_test();

        // ------------------------------------------------------------------
        // T7: clr в середине потока перечитывает RAM с начала.
        // ------------------------------------------------------------------
        fill_synth();
        exp_keys = golden_keyscnt(shadow[0]);
        reset_and_program(LOAD_WORDS);
        wait_ready(exp_keys, "T7 init");
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd7;
        repeat (3) begin
            @(posedge clk); #1;
        end
        skip_bits_en = 1'b0;
        clr = 1'b1;
        @(posedge clk); #1;
        clr = 1'b0;
        if (re_b !== 1'b0 || keyscnt !== 8'h00 || databyte !== 8'h00)
            fail("T7 outputs not cleared by clr");
        wait_ready(exp_keys, "T7 reinit");
        check_read_log(4, "T7 reinit");
        check_hold(0, exp_keys, "T7 first databyte");

        // Финальные пустые такты.
        rst           = 1'b1;
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;
        we_a          = 1'b0;
        repeat (10) @(posedge clk); #1;

        $display("[INFO] TEST PASSED");
        $finish;
    end

endmodule
