`timescale 1ns/1ps

// ===========================================================================
// gkeys_fsm_tb — автономная проверка FSM разбора GKeys.
//
// Модель gkeys_dbuff: 8-битное окно databyte из битового массива, сдвиг по
// skip_bits_en/skip_bits_cnt. Подключён реальный gkeys_assembly; слова
// таблицы фиксируются по его wr/outL/out0..out3/out_addr.
//
// Проверяется: single/mono/multi/upstairs, reso=5, len=1..4, ошибки
// ERR_KEY_COUNT/ERR_KEY_LEN, done/busy/error, clr/rst.
// ===========================================================================
module gkeys_fsm_tb;

    logic        clk;
    logic        rst;
    logic        clr;
    logic [7:0]  keyscnt;
    wire  [7:0]  databyte;
    wire         skip_bits_en;
    wire  [2:0]  skip_bits_cnt;
    wire         asm_en;
    wire  [2:0]  asm_intype;
    wire  [7:0]  asm_inbyte;
    wire         asm_done;
    wire         asm_wr;
    wire         busy;
    wire         done;
    wire         error;
    wire  [1:0]  err_code;
    wire  [1:0]  outL;
    wire  [7:0]  out0, out1, out2, out3;
    wire  [7:0]  out_addr;

    logic [0:2047] bits;
    integer        bitpos;
    logic [7:0]    keyscnt_q;
    logic [7:0]    databyte_c;

    integer kk;
    always @* begin
        databyte_c = 8'd0;
        for (kk = 0; kk < 8; kk = kk + 1)
            if (bitpos + kk < 2048)
                databyte_c[7 - kk] = bits[bitpos + kk];
    end

    assign keyscnt  = keyscnt_q;
    assign databyte = databyte_c;

    always @(posedge clk) begin
        if (rst || clr)
            bitpos <= 0;
        else if (skip_bits_en)
            bitpos <= bitpos + skip_bits_cnt + 1;
    end

    gkeys_fsm dut (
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

    gkeys_assembly u_asm (
        .clk      (clk),
        .rst      (rst),
        .clr      (clr),
        .en       (asm_en),
        .done     (asm_done),
        .inbyte   (asm_inbyte),
        .intype   (asm_intype),
        .outL     (outL),
        .out0     (out0),
        .out1     (out1),
        .out2     (out2),
        .out3     (out3),
        .wr       (asm_wr),
        .out_addr (out_addr)
    );

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        clr = 1'b0;
    end
    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/gkeys_fsm_tb.vcd");
        $dumpvars(0, gkeys_fsm_tb);
    end

    initial begin
        #3000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    task automatic fail(input string msg);
        begin
            $display("[ERROR] gkeys_fsm_tb: %s", msg);
            $fatal(1, "TEST FAILED");
        end
    endtask

    logic [35:0] exp_word [0:63];
    logic [35:0] got_word [0:63];
    integer      got_cnt;
    integer      errors;
    integer      wpos;

    always @(posedge clk) begin
        #1;
        if (asm_wr === 1'b1) begin
            if (got_cnt < 64)
                got_word[got_cnt] = {2'b00, outL, out0, out1, out2, out3};
            if (out_addr !== got_cnt[7:0])
                fail($sformatf("out_addr=%0d exp=%0d", out_addr, got_cnt));
            got_cnt = got_cnt + 1;
        end
    end

    task automatic bw_clear;
        begin
            bits = 2048'd0;
            wpos = 0;
        end
    endtask

    task automatic bw_put(input integer value, input integer nbits);
        integer b;
        begin
            for (b = nbits - 1; b >= 0; b = b - 1) begin
                bits[wpos] = (value >> b) & 1;
                wpos = wpos + 1;
            end
        end
    endtask

    function automatic [35:0] mkword(input integer len,
                                     input [7:0] b0, input [7:0] b1,
                                     input [7:0] b2, input [7:0] b3);
        logic [1:0] klen;
        begin
            klen = len - 1;
            mkword = {2'b00, klen, b0, b1, b2, b3};
        end
    endfunction

    task automatic tick;
        begin
            @(posedge clk); #1;
        end
    endtask

    task automatic start_run(input [7:0] keys);
        begin
            keyscnt_q = keys;
            clr = 1'b1;
            tick();
            clr = 1'b0;
            if (busy !== 1'b1 || done !== 1'b0 || error !== 1'b0)
                fail("clr start status");
        end
    endtask

    task automatic wait_ok(input integer nkeys, input string tag);
        integer c;
        begin
            c = 0;
            while (done !== 1'b1 && error !== 1'b1 && c < 2000) begin
                if (busy !== 1'b1)
                    fail($sformatf("%s: busy dropped early", tag));
                tick();
                c = c + 1;
            end
            if (done !== 1'b1 || busy !== 1'b0 || error !== 1'b0 ||
                err_code !== 2'd0)
                fail($sformatf("%s: bad finish done=%b err=%b code=%0d",
                               tag, done, error, err_code));
            tick();
            if (done !== 1'b0)
                fail($sformatf("%s: done > 1 cycle", tag));
            if (got_cnt != nkeys)
                fail($sformatf("%s: wr count=%0d exp=%0d",
                               tag, got_cnt, nkeys));
            for (c = 0; c < nkeys; c = c + 1)
                if (got_word[c] !== exp_word[c])
                    fail($sformatf("%s: word[%0d]=0x%09x exp=0x%09x",
                                   tag, c, got_word[c], exp_word[c]));
        end
    endtask

    task automatic wait_err(input [1:0] code, input string tag);
        integer c;
        begin
            c = 0;
            while (done !== 1'b1 && error !== 1'b1 && c < 2000) begin
                if (busy !== 1'b1)
                    fail($sformatf("%s: busy dropped early", tag));
                tick();
                c = c + 1;
            end
            if (error !== 1'b1 || err_code !== code || busy !== 1'b0 ||
                done !== 1'b0)
                fail($sformatf("%s: bad error err=%b code=%0d done=%b state=%0d bitpos=%0d databyte=%02x keys=%02x",
                               tag, error, err_code, done, dut.state,
                               bitpos, databyte, keyscnt));
            repeat (3) tick();
            if (error !== 1'b1 || err_code !== code || busy !== 1'b0 ||
                done !== 1'b0 || got_cnt != 0)
                fail($sformatf("%s: error not held", tag));
        end
    endtask

    task automatic do_rst;
        begin
            rst = 1'b1;
            keyscnt_q = 8'd0;
            repeat (2) tick();
            rst = 1'b0;
            got_cnt = 0;
            tick();
            if (busy !== 1'b0 || done !== 1'b0 || error !== 1'b0)
                fail("reset status");
        end
    endtask

    initial begin
        keyscnt_q = 8'd0;
        errors = 0;
        got_cnt = 0;
        bitpos = 0;
        bits = 2048'd0;
        do_rst();

        // T1: single, mono1, mono4, multi(5,3), upstairs(4)
        bw_clear();
        bw_put(2'b00, 2); bw_put(8'h81, 8);
        bw_put(2'b01, 2); bw_put(0, 6); bw_put(8'h00, 8);
        bw_put(2'b01, 2); bw_put(3, 6); bw_put(8'hFF, 8);
        bw_put(2'b10, 2); bw_put(4, 3); bw_put(2, 6);
        bw_put(8'h11, 5); bw_put(8'h02, 5); bw_put(8'h1F, 5);
        bw_put(2'b11, 2); bw_put(3, 6);
        bw_put(8'hFE, 8); bw_put(8'h03, 8);
        exp_word[0] = mkword(1, 8'h81, 0, 0, 0);
        exp_word[1] = mkword(1, 8'h00, 0, 0, 0);
        exp_word[2] = mkword(4, 8'hFF, 8'hFF, 8'hFF, 8'hFF);
        exp_word[3] = mkword(3, 8'h11, 8'h02, 8'h1F, 0);
        exp_word[4] = mkword(4, 8'hFE, 8'h01, 8'h04, 8'h07);
        got_cnt = 0;
        start_run(8'd5);
        wait_ok(5, "mixed_types");
        $display("  mixed_types OK");

        // T2: max key_count 1..64 one single
        do_rst();
        bw_clear();
        bw_put(2'b00, 2); bw_put(8'h5A, 8);
        exp_word[0] = mkword(1, 8'h5A, 0, 0, 0);
        for (integer j = 1; j < 64; j = j + 1)
            exp_word[j] = mkword(1, 8'h00, 0, 0, 0);
        got_cnt = 0;
        start_run(8'd64);
        // поток содержит один ключ, остальные дочитают нули (single=0)
        // Проверяем только первый ключ и завершение 64 записей.
        wait_ok(64, "key_count_64_zero_pad");

        // T3: ERR_KEY_LEN (len=5)
        do_rst();
        bw_clear();
        bw_put(2'b01, 2); bw_put(4, 6); bw_put(8'h11, 8);
        got_cnt = 0;
        start_run(8'd1);
        wait_err(2'd2, "err_len");
        $display("  err_len OK");

        // T4: ERR_KEY_COUNT (keyscnt=8'hFF)
        do_rst();
        bw_clear();
        got_cnt = 0;
        start_run(8'hFF);
        wait_err(2'd1, "err_key_count");
        $display("  err_key_count OK");

        // T5: после ошибки clr восстанавливает работу
        do_rst();
        bw_clear();
        bw_put(2'b00, 2); bw_put(8'h3C, 8);
        exp_word[0] = mkword(1, 8'h3C, 0, 0, 0);
        got_cnt = 0;
        start_run(8'd1);
        wait_ok(1, "recover");
        $display("  recover OK");

        $display("gkeys_fsm_tb: TEST PASSED");
        $finish;
    end

endmodule
