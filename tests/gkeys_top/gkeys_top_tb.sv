`timescale 1ns/1ps

// ===========================================================================
// gkeys_top_tb — базовая верификация top DUT gkeys_top.
//
// Проверяется через внешние порты gkeys_top:
//   * вход — порт A DPORT_RAM_512x16 (предзагрузка 16-битных слов потока);
//   * clr/rst, busy/done/error/err_code;
//   * типы 00..11, длины 1..4, reso 1..8, upstairs, key_count 1..64, паддинг;
//   * ошибки ERR_KEY_COUNT (keyscnt=8'hFF) и ERR_KEY_LEN;
//   * чтение таблицы rd_en/rd_addr/rd_data (порт B DPORT_RAM_256x36).
//
// DUT: src/gkeys/gkeys_top.v (+ gkeys_dbuff, gkeys_fsm, gkeys_assembly, RAM).
// TB: SystemVerilog-2012.
// ===========================================================================
module gkeys_top_tb;

    logic        clk;
    logic        rst;
    logic        clr;
    logic        we_a;
    logic [8:0]  addr_a;
    logic [15:0] wdata_a;
    wire         busy;
    wire         done;
    wire         error;
    wire  [1:0]  err_code;
    logic        rd_en;
    logic [7:0]  rd_addr;
    wire  [35:0] rd_data;

    gkeys_top dut (
        .clk      (clk),
        .rst      (rst),
        .clr      (clr),
        .we_a     (we_a),
        .addr_a   (addr_a),
        .wdata_a  (wdata_a),
        .busy     (busy),
        .done     (done),
        .error    (error),
        .err_code (err_code),
        .rd_en    (rd_en),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        #10000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    initial begin
        $dumpfile("build/gkeys_top_tb.vcd");
        $dumpvars(0, gkeys_top_tb);
    end

    integer errors;
    integer done_pulses;
    integer table_we_cnt;

    always @(posedge clk) begin
        #1;
        if (done === 1'b1) done_pulses = done_pulses + 1;
        if (dut.asm_wr === 1'b1) table_we_cnt = table_we_cnt + 1;
    end

    logic [7:0]  stream_mem [0:1023];
    logic [35:0] exp_words  [0:63];
    integer      bitpos;
    integer      stream_nbytes;
    integer      stream_nwords;

    task automatic bw_clear;
        integer i;
        begin
            for (i = 0; i < 1024; i = i + 1) stream_mem[i] = 8'h00;
            bitpos = 0;
            stream_nbytes = 0;
            stream_nwords = 0;
        end
    endtask

    task automatic bw_put(input [15:0] value, input integer nbits);
        integer b;
        begin
            for (b = nbits - 1; b >= 0; b = b - 1) begin
                if (value[b])
                    stream_mem[bitpos >> 3] =
                        stream_mem[bitpos >> 3] |
                        (8'h80 >> (bitpos & 7));
                bitpos = bitpos + 1;
            end
        end
    endtask

    task automatic bw_finish(input logic padbit);
        begin
            while ((bitpos & 7) != 0) begin
                if (padbit)
                    stream_mem[bitpos >> 3] =
                        stream_mem[bitpos >> 3] |
                        (8'h80 >> (bitpos & 7));
                bitpos = bitpos + 1;
            end
            stream_nbytes = bitpos >> 3;
            stream_nwords = (stream_nbytes + 1) >> 1;
        end
    endtask

    task automatic bw_header(input integer nkeys);
        begin
            bw_put(nkeys - 1, 16);
        end
    endtask

    task automatic bw_single(input [7:0] value);
        begin
            bw_put(2'd0, 2);
            bw_put(value, 8);
        end
    endtask

    task automatic bw_mono(input integer len, input [7:0] value);
        begin
            bw_put(2'd1, 2);
            bw_put(len - 1, 6);
            bw_put(value, 8);
        end
    endtask

    task automatic bw_multi(input integer reso, input integer len,
                            input [7:0] v0, input [7:0] v1,
                            input [7:0] v2, input [7:0] v3);
        begin
            bw_put(2'd2, 2);
            bw_put(reso - 1, 3);
            bw_put(len - 1, 6);
            if (len > 0) bw_put(v0, reso);
            if (len > 1) bw_put(v1, reso);
            if (len > 2) bw_put(v2, reso);
            if (len > 3) bw_put(v3, reso);
        end
    endtask

    task automatic bw_upstairs(input integer len,
                               input [7:0] first, input [7:0] step);
        begin
            bw_put(2'd3, 2);
            bw_put(len - 1, 6);
            bw_put(first, 8);
            bw_put(step, 8);
        end
    endtask

    function automatic [7:0] upbyte(input [7:0] first,
                                    input [7:0] step, input integer n);
        begin
            upbyte = first + (n * step);
        end
    endfunction

    function automatic [35:0] mkword(input integer len,
                                     input [7:0] b0, input [7:0] b1,
                                     input [7:0] b2, input [7:0] b3);
        logic [1:0] klen;
        begin
            klen = len - 1;
            mkword = {2'b00, klen, b0, b1, b2, b3};
        end
    endfunction

    task automatic check(input logic cond, input string msg);
        begin
            if (cond !== 1'b1) begin
                $display("[ERROR] %s", msg);
                errors = errors + 1;
            end
        end
    endtask

    task automatic do_reset;
        begin
            rst     = 1'b1;
            clr     = 1'b0;
            we_a    = 1'b0;
            addr_a  = 9'd0;
            wdata_a = 16'd0;
            rd_en   = 1'b0;
            rd_addr = 8'h00;
            repeat (5) @(negedge clk);
            rst = 1'b0;
            repeat (10) @(posedge clk); #1;
            check(busy === 1'b0 && done === 1'b0 && error === 1'b0 &&
                  err_code === 2'd0, "state after reset");
        end
    endtask

    // Предзагрузка потока в DPORT_RAM_512x16 через порт A.
    task automatic program_stream;
        integer i;
        integer b0, b1;
        begin
            for (i = 0; i < stream_nwords; i = i + 1) begin
                b0 = 2 * i;
                b1 = 2 * i + 1;
                we_a    = 1'b1;
                addr_a  = i[8:0];
                wdata_a = {stream_mem[b0],
                           (b1 < stream_nbytes) ? stream_mem[b1] : 8'h00};
                @(posedge clk); #1;
            end
            we_a    = 1'b0;
            addr_a  = 9'd0;
            wdata_a = 16'd0;
        end
    endtask

    task automatic start_clr;
        begin
            we_a = 1'b0;
            clr  = 1'b1;
            @(posedge clk); #1;
            clr = 1'b0;
            check(busy === 1'b1 && done === 1'b0 && error === 1'b0 &&
                  err_code === 2'd0, "clr start status");
        end
    endtask

    task automatic wait_finish(input integer max_cycles, input string tag);
        integer c;
        logic fin;
        begin
            c = 0;
            fin = (done === 1'b1) || (error === 1'b1);
            while (!fin && (c < max_cycles)) begin
                if (busy !== 1'b1) begin
                    $display("[ERROR] %s: busy dropped before done/error", tag);
                    errors = errors + 1;
                    c = max_cycles;
                end else begin
                    @(posedge clk); #1;
                    c = c + 1;
                    fin = (done === 1'b1) || (error === 1'b1);
                end
            end
            if (!fin) begin
                $display("[ERROR] %s: timeout waiting done/error", tag);
                errors = errors + 1;
            end
        end
    endtask

    task automatic check_table(input integer nkeys, input string tag);
        integer k;
        begin
            for (k = 0; k < nkeys; k = k + 1) begin
                if (k > 0) begin
                    rd_en   = 1'b1;
                    rd_addr = k[7:0];
                    #1;
                    if (rd_data !== exp_words[k - 1]) begin
                        $display("[ERROR] %s: rd_data changed before posedge k=%0d",
                                 tag, k);
                        errors = errors + 1;
                    end
                    @(posedge clk); #1;
                end else begin
                    rd_en   = 1'b1;
                    rd_addr = 8'd0;
                    @(posedge clk); #1;
                end
                if (rd_data !== exp_words[k]) begin
                    $display("[ERROR] %s: word[%0d]=0x%09x exp=0x%09x",
                             tag, k, rd_data, exp_words[k]);
                    errors = errors + 1;
                end
                rd_en   = 1'b0;
                rd_addr = 8'hFF;
                @(posedge clk); #1;
                if (rd_data !== exp_words[k]) begin
                    $display("[ERROR] %s: hold word[%0d]=0x%09x exp=0x%09x",
                             tag, k, rd_data, exp_words[k]);
                    errors = errors + 1;
                end
            end
            rd_en   = 1'b0;
            rd_addr = 8'h00;
        end
    endtask

    task automatic finish_ok(input integer nkeys, input string tag);
        begin
            wait_finish(30000, tag);
            if (done !== 1'b1 || busy !== 1'b0 || error !== 1'b0 ||
                err_code !== 2'd0) begin
                $display("[ERROR] %s: status done=%b busy=%b error=%b code=%0d",
                         tag, done, busy, error, err_code);
                errors = errors + 1;
            end
            @(posedge clk); #1;
            if (done !== 1'b0) begin
                $display("[ERROR] %s: done longer than 1 cycle", tag);
                errors = errors + 1;
            end
            if (done_pulses != 1) begin
                $display("[ERROR] %s: done_pulses=%0d exp=1",
                         tag, done_pulses);
                errors = errors + 1;
            end
            check(busy === 1'b0 && error === 1'b0 && err_code === 2'd0,
                  {tag, ": final status"});
            check_table(nkeys, tag);
        end
    endtask

    task automatic expect_error(input [1:0] code, input string tag);
        begin
            wait_finish(30000, tag);
            if (error !== 1'b1 || err_code !== code || busy !== 1'b0 ||
                done !== 1'b0) begin
                $display("[ERROR] %s: error=%b code=%0d busy=%b done=%b exp=%0d",
                         tag, error, err_code, busy, done, code);
                errors = errors + 1;
            end
            repeat (3) @(posedge clk); #1;
            if (error !== 1'b1 || err_code !== code || busy !== 1'b0 ||
                done !== 1'b0 || done_pulses != 0) begin
                $display("[ERROR] %s: post-error done=%b pulses=%0d",
                         tag, done, done_pulses);
                errors = errors + 1;
            end
        end
    endtask

    // ------------------------------------------------------------------
    // Синтетические потоки
    // ------------------------------------------------------------------
    task automatic build_single_5a;
        begin
            bw_clear();
            bw_header(1);
            bw_single(8'h5A);
            bw_finish(1'b0);
            exp_words[0] = mkword(1, 8'h5A, 8'h00, 8'h00, 8'h00);
        end
    endtask

    task automatic build_all_types;
        begin
            bw_clear();
            bw_header(7);
            bw_single(8'h81);
            bw_mono(1, 8'h00);
            bw_mono(4, 8'hFF);
            bw_multi(1, 1, 8'h01, 8'h00, 8'h00, 8'h00);
            bw_multi(8, 4, 8'h00, 8'h7F, 8'h80, 8'hFF);
            bw_upstairs(1, 8'hAA, 8'h01);
            bw_upstairs(4, 8'hFE, 8'h03);
            bw_finish(1'b0);
            exp_words[0] = mkword(1, 8'h81, 8'h00, 8'h00, 8'h00);
            exp_words[1] = mkword(1, 8'h00, 8'h00, 8'h00, 8'h00);
            exp_words[2] = mkword(4, 8'hFF, 8'hFF, 8'hFF, 8'hFF);
            exp_words[3] = mkword(1, 8'h01, 8'h00, 8'h00, 8'h00);
            exp_words[4] = mkword(4, 8'h00, 8'h7F, 8'h80, 8'hFF);
            exp_words[5] = mkword(1, 8'hAA, 8'h00, 8'h00, 8'h00);
            exp_words[6] = mkword(4, 8'hFE, 8'h01, 8'h04, 8'h07);
        end
    endtask

    task automatic build_len_sweep;
        integer len;
        integer k;
        logic [7:0] val;
        logic [7:0] m0, m1, m2, m3;
        logic [7:0] first, step;
        begin
            bw_clear();
            bw_header(12);
            k = 0;
            for (len = 1; len <= 4; len = len + 1) begin
                val = 8'h10 + len;
                bw_mono(len, val);
                exp_words[k] = mkword(
                    len, val, (len >= 2) ? val : 8'h00,
                    (len >= 3) ? val : 8'h00,
                    (len >= 4) ? val : 8'h00);
                k = k + 1;

                m0 = (0 * 7 + len) & 8'h1F;
                m1 = (1 * 7 + len) & 8'h1F;
                m2 = (2 * 7 + len) & 8'h1F;
                m3 = (3 * 7 + len) & 8'h1F;
                bw_multi(5, len, m0, m1, m2, m3);
                exp_words[k] = mkword(
                    len, m0, (len >= 2) ? m1 : 8'h00,
                    (len >= 3) ? m2 : 8'h00,
                    (len >= 4) ? m3 : 8'h00);
                k = k + 1;

                first = 8'h10 + len;
                step  = 8'h11;
                bw_upstairs(len, first, step);
                exp_words[k] = mkword(
                    len,
                    upbyte(first, step, 0),
                    (len >= 2) ? upbyte(first, step, 1) : 8'h00,
                    (len >= 3) ? upbyte(first, step, 2) : 8'h00,
                    (len >= 4) ? upbyte(first, step, 3) : 8'h00);
                k = k + 1;
            end
            bw_finish(1'b0);
        end
    endtask

    task automatic build_reso_sweep;
        integer reso;
        integer mask;
        logic [7:0] v0, v1, v2, v3;
        begin
            bw_clear();
            bw_header(8);
            for (reso = 1; reso <= 8; reso = reso + 1) begin
                mask = (1 << reso) - 1;
                v0 = 8'h00;
                v1 = 8'h01;
                v2 = mask;
                v3 = mask >> 1;
                bw_multi(reso, 4, v0, v1, v2, v3);
                exp_words[reso - 1] = mkword(4, v0, v1, v2, v3);
            end
            bw_finish(1'b0);
        end
    endtask

    task automatic build_max_stream_64;
        integer i;
        logic [7:0] v0, v1, v2, v3;
        begin
            bw_clear();
            bw_header(64);
            for (i = 0; i < 64; i = i + 1) begin
                v0 = i & 8'hFF;
                v1 = (8'hFF - i) & 8'hFF;
                v2 = (i * 3) & 8'hFF;
                v3 = 8'h80 | (i & 8'h7F);
                bw_multi(8, 4, v0, v1, v2, v3);
                exp_words[i] = mkword(4, v0, v1, v2, v3);
            end
            bw_finish(1'b0);
        end
    endtask

    task automatic run_synthetic(input integer nkeys, input string tag);
        begin
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(nkeys, tag);
            $display("  %s OK (%0d bytes)", tag, stream_nbytes);
        end
    endtask

    task automatic test_err_key_count;
        begin
            bw_clear();
            bw_header(65);
            bw_single(8'h12);
            bw_finish(1'b0);
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            expect_error(2'd1, "err_key_count");
            build_single_5a();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(1, "err_key_count_recover");
            $display("  err_key_count OK");
        end
    endtask

    task automatic test_err_len;
        begin
            // mono len=5
            bw_clear();
            bw_header(1);
            bw_put(2'd1, 2);
            bw_put(4, 6);
            bw_put(8'h11, 8);
            bw_finish(1'b0);
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            expect_error(2'd2, "err_len_mono");

            // multi len=5
            bw_clear();
            bw_header(1);
            bw_put(2'd2, 2);
            bw_put(2, 3);
            bw_put(4, 6);
            bw_put(8'h00, 8);
            bw_finish(1'b0);
            program_stream();
            done_pulses = 0;
            start_clr();
            expect_error(2'd2, "err_len_multi");

            // upstairs len=5
            bw_clear();
            bw_header(1);
            bw_put(2'd3, 2);
            bw_put(4, 6);
            bw_put(8'h00, 8);
            bw_put(8'h01, 8);
            bw_finish(1'b0);
            program_stream();
            done_pulses = 0;
            start_clr();
            expect_error(2'd2, "err_len_upstairs");
            $display("  err_len OK");
        end
    endtask

    task automatic test_clr_midstream;
        integer i;
        begin
            build_all_types();
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            repeat (5) @(posedge clk); #1;
            clr = 1'b1;
            @(posedge clk); #1;
            clr = 1'b0;
            check(busy === 1'b1 && done === 1'b0 && error === 1'b0 &&
                  done_pulses == 0, "clr midstream status");
            repeat (5) @(posedge clk); #1;
            check(busy === 1'b1 && done === 1'b0 && error === 1'b0 &&
                  done_pulses == 0, "clr midstream no phantom done");
            finish_ok(7, "clr_midstream");
            $display("  clr_midstream OK");
        end
    endtask

    task automatic test_clr_after_done;
        integer tw_before;
        begin
            build_all_types();
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(7, "after_done_first");
            tw_before = table_we_cnt;
            repeat (10) @(posedge clk); #1;
            check(busy === 1'b0 && done === 1'b0 && error === 1'b0 &&
                  err_code === 2'd0 && done_pulses == 1 &&
                  table_we_cnt == tw_before, "idle after done");
            check_table(7, "after_done_hold");
            build_single_5a();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(1, "after_done_second");
            $display("  clr_after_done OK");
        end
    endtask

    task automatic test_rst_midstream;
        begin
            build_all_types();
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            repeat (5) @(posedge clk); #1;
            rst = 1'b1;
            repeat (2) @(posedge clk); #1;
            check(busy === 1'b0 && done === 1'b0 && error === 1'b0 &&
                  err_code === 2'd0 && done_pulses == 0,
                  "rst midstream status");
            rst = 1'b0;
            repeat (6) @(posedge clk); #1;
            check(busy === 1'b0 && done === 1'b0 && error === 1'b0 &&
                  done_pulses == 0, "idle after rst before clr");
            done_pulses = 0;
            start_clr();
            finish_ok(7, "rst_midstream_recover");
            $display("  rst_midstream OK");
        end
    endtask

    task automatic test_err_len_after_keys;
        integer tw_before;
        begin
            bw_clear();
            bw_header(5);
            bw_single(8'h11);
            exp_words[0] = mkword(1, 8'h11, 8'h00, 8'h00, 8'h00);
            bw_mono(4, 8'h22);
            exp_words[1] = mkword(4, 8'h22, 8'h22, 8'h22, 8'h22);
            bw_multi(5, 3, 8'h01, 8'h02, 8'h03, 8'h00);
            exp_words[2] = mkword(3, 8'h01, 8'h02, 8'h03, 8'h00);
            bw_put(2'd1, 2);
            bw_put(4, 6);
            bw_put(8'h33, 8);
            bw_finish(1'b0);
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            expect_error(2'd2, "err_len_after_keys");
            check_table(3, "err_len_after_keys_partial");
            tw_before = table_we_cnt;
            repeat (5) @(posedge clk); #1;
            check(error === 1'b1 && err_code === 2'd2 && busy === 1'b0 &&
                  done === 1'b0 && done_pulses == 0 &&
                  table_we_cnt == tw_before, "error state held");
            build_single_5a();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(1, "err_len_after_keys_recover");
            $display("  err_len_after_keys OK");
        end
    endtask

    task automatic test_table_unused;
        logic [35:0] held;
        begin
            build_single_5a();
            do_reset();
            program_stream();
            done_pulses = 0;
            start_clr();
            finish_ok(1, "table_unused_base");
            rd_en   = 1'b1;
            rd_addr = 8'd0;
            @(posedge clk); #1;
            check(rd_data === exp_words[0], "table word 0");
            rd_en   = 1'b1;
            rd_addr = 8'd200;
            @(posedge clk); #1;
            held = rd_data;
            check(busy === 1'b0 && done === 1'b0 && error === 1'b0 &&
                  err_code === 2'd0, "status after unused rd");
            rd_en   = 1'b0;
            rd_addr = 8'd0;
            repeat (2) @(posedge clk); #1;
            check(rd_data === held, "rd_data hold on unused addr");
            check_table(1, "table_unused_again");
            $display("  table_unused OK");
        end
    endtask

    task automatic test_we_gated;
        begin
            bw_clear();
            bw_header(1);
            bw_single(8'h5A);
            bw_finish(1'b0);
            do_reset();
            program_stream();
            // запись во время clr не должна менять RAM
            we_a    = 1'b1;
            addr_a  = 9'd0;
            wdata_a = 16'hDEAD;
            clr     = 1'b1;
            @(posedge clk); #1;
            clr     = 1'b0;
            we_a    = 1'b0;
            check(dut.u_ram_stream.mem[0] === 16'h0000,
                  "we_a gated during clr");
            // rst прерывает операцию
            rst = 1'b1;
            repeat (2) @(posedge clk); #1;
            rst = 1'b0;
            $display("  we_gated OK");
        end
    endtask

    initial begin
        clk          = 1'b0;
        rst          = 1'b1;
        clr          = 1'b0;
        we_a         = 1'b0;
        addr_a       = 9'd0;
        wdata_a      = 16'd0;
        rd_en        = 1'b0;
        rd_addr      = 8'h00;
        errors       = 0;
        done_pulses  = 0;
        table_we_cnt = 0;
        bitpos       = 0;
        stream_nbytes = 0;
        stream_nwords = 0;

        #1;
        $display("=== T1: synthetic types/len/reso/key_count ===");
        build_all_types();
        run_synthetic(7, "syn_all_types");
        build_len_sweep();
        run_synthetic(12, "syn_len_sweep");
        build_reso_sweep();
        run_synthetic(8, "syn_reso_sweep");
        build_max_stream_64();
        if (stream_nbytes != 346) begin
            $display("[ERROR] max_stream size=%0d exp=346", stream_nbytes);
            errors = errors + 1;
        end
        run_synthetic(64, "syn_max_stream_64");

        $display("=== T2: errors ===");
        test_err_key_count();
        test_err_len();
        test_err_len_after_keys();

        $display("=== T3: clr/rst ===");
        test_clr_midstream();
        test_clr_after_done();
        test_rst_midstream();
        test_we_gated();
        test_table_unused();

        $display("=== FINAL: errors=%0d ===", errors);
        if (errors == 0) begin
            $display("[INFO] TEST PASSED");
            $finish;
        end else begin
            $display("[ERROR] TEST FAILED (%0d errors)", errors);
            $fatal(1, "TEST FAILED");
        end
    end

endmodule
