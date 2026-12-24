`timescale 1ns/1ps

// ===========================================================================
// gkeys_assembly_tb — проверка сборки GKeys для записи в таблицу.
//
// Проверяется:
//   * синхронный rst (приоритет над en/done), сброс выходов и адреса;
//   * запись байтов по intype=0..3 и длины (младшие 2 бита inbyte) по
//     intype=4; игнорирование intype=5..7;
//   * формирование ключей длиной 1..4 байта (single/mono/multi/upstairs
//     последовательности полей), маскирование неиспользуемых байт нулями;
//   * фиксация результата по done с учётом en того же такта, импульс wr
//     на следующем такте, удержание outL/out0..out3/out_addr;
//   * done без en и удержание done=1 два такта (два завершения ключей);
//   * последовательный адрес out_addr 0..63, заворот 63 -> 0;
//   * rst в середине ключа и в такте wr=1;
//   * подача en каждый такт без пузырей и удержание результата после wr.
//
// DUT: src/gkeys/gkeys_assembly.v.
// TB: SystemVerilog-2012.
// ===========================================================================
module gkeys_assembly_tb;

    logic        clk;
    logic        rst;
    logic        clr;
    logic        en;
    logic        done;
    logic [7:0]  inbyte;
    logic [2:0]  intype;

    wire  [1:0]  outL;
    wire  [7:0]  out0;
    wire  [7:0]  out1;
    wire  [7:0]  out2;
    wire  [7:0]  out3;
    wire         wr;
    wire  [7:0]  out_addr;

    gkeys_assembly dut (
        .clk      (clk),
        .rst      (rst),
        .clr      (clr),
        .en       (en),
        .done     (done),
        .inbyte   (inbyte),
        .intype   (intype),
        .outL     (outL),
        .out0     (out0),
        .out1     (out1),
        .out2     (out2),
        .out3     (out3),
        .wr       (wr),
        .out_addr (out_addr)
    );

    initial begin
        clk    = 1'b0;
        rst    = 1'b1;
        clr    = 1'b0;
        en     = 1'b0;
        done   = 1'b0;
        inbyte = 8'h00;
        intype = 3'd0;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/gkeys_assembly_tb.vcd");
        $dumpvars(0, gkeys_assembly_tb);
    end

    // Watchdog
    initial begin
        #2000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    task automatic fail(input string msg);
        begin
            $display("[ERROR] gkeys_assembly_tb: %s", msg);
            $fatal(1, "TEST FAILED");
        end
    endtask

    task automatic tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task automatic idle_inputs;
        begin
            en     = 1'b0;
            done   = 1'b0;
            inbyte = 8'h00;
            intype = 3'd0;
        end
    endtask

    task automatic do_reset;
        begin
            idle_inputs();
            rst = 1'b1;
            tick();
            rst = 1'b0;
        end
    endtask

    task automatic pulse_en(input logic [2:0] t, input logic [7:0] b);
        begin
            en     = 1'b1;
            done   = 1'b0;
            intype = t;
            inbyte = b;
            tick();
            en     = 1'b0;
            intype = 3'd0;
            inbyte = 8'h00;
        end
    endtask

    task automatic pulse_done;
        begin
            en   = 1'b0;
            done = 1'b1;
            tick();
            done = 1'b0;
        end
    endtask

    task automatic check_out(
        input logic [1:0] eL,
        input logic [7:0] e0,
        input logic [7:0] e1,
        input logic [7:0] e2,
        input logic [7:0] e3,
        input logic       ewr,
        input logic [7:0] eaddr,
        input string      tag
    );
        begin
            if (outL !== eL ||
                out0 !== e0 || out1 !== e1 || out2 !== e2 || out3 !== e3 ||
                wr !== ewr || out_addr !== eaddr) begin
                fail($sformatf(
                    "%s: got L=%0d b=%02x %02x %02x %02x wr=%b addr=%02x; exp L=%0d b=%02x %02x %02x %02x wr=%b addr=%02x",
                    tag, outL, out0, out1, out2, out3, wr, out_addr,
                    eL, e0, e1, e2, e3, ewr, eaddr));
            end
        end
    endtask

    integer i;

    initial begin
        // ------------------------------------------------------------------
        // T0: синхронный сброс и его приоритет над en/done.
        // ------------------------------------------------------------------
        rst = 1'b1;
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00, "T0 reset");

        en     = 1'b1;
        done   = 1'b1;
        intype = 3'd0;
        inbyte = 8'hAA;
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T0 rst priority over en/done");

        idle_inputs();
        rst = 1'b0;
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T0 after rst release");

        // ------------------------------------------------------------------
        // T1: ключи длиной 1..4 байта, маскирование неиспользуемых байт.
        // ------------------------------------------------------------------
        // single: 1 байт, len=0.
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h5A);
        pulse_done();
        check_out(2'd0, 8'h5A, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T1 single done");
        tick();
        check_out(2'd0, 8'h5A, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T1 single hold");

        // mono: 2 байта, len=1 (поля в произвольном порядке).
        pulse_en(3'd1, 8'h22);
        pulse_en(3'd4, 8'h01);
        pulse_en(3'd0, 8'h11);
        pulse_done();
        check_out(2'd1, 8'h11, 8'h22, 8'h00, 8'h00, 1'b1, 8'h01,
                  "T1 mono len2");
        tick();

        // multi: 3 байта, len=2.
        pulse_en(3'd2, 8'h33);
        pulse_en(3'd0, 8'h31);
        pulse_en(3'd4, 8'h02);
        pulse_en(3'd1, 8'h32);
        pulse_done();
        check_out(2'd2, 8'h31, 8'h32, 8'h33, 8'h00, 1'b1, 8'h02,
                  "T1 len3");
        tick();

        // upstairs: 4 байта, len=3.
        pulse_en(3'd3, 8'hA4);
        pulse_en(3'd0, 8'hA1);
        pulse_en(3'd1, 8'hA2);
        pulse_en(3'd2, 8'hA3);
        pulse_en(3'd4, 8'h03);
        pulse_done();
        check_out(2'd3, 8'hA1, 8'hA2, 8'hA3, 8'hA4, 1'b1, 8'h03,
                  "T1 len4");
        tick();

        // Записаны все 4 байта, но len=1 -> out2/out3 обнуляются.
        pulse_en(3'd0, 8'hB0);
        pulse_en(3'd1, 8'hB1);
        pulse_en(3'd2, 8'hB2);
        pulse_en(3'd3, 8'hB3);
        pulse_en(3'd4, 8'h01);
        pulse_done();
        check_out(2'd1, 8'hB0, 8'hB1, 8'h00, 8'h00, 1'b1, 8'h04,
                  "T1 mask above len");
        tick();

        // После 4-байтного ключа новый single не содержит остатков.
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h0F);
        pulse_done();
        check_out(2'd0, 8'h0F, 8'h00, 8'h00, 8'h00, 1'b1, 8'h05,
                  "T1 single after len4");
        tick();

        // ------------------------------------------------------------------
        // T2: intype=5..7 игнорируются; outL = младшие 2 бита inbyte.
        // ------------------------------------------------------------------
        do_reset();
        pulse_en(3'd0, 8'h11);
        pulse_en(3'd5, 8'h55);
        pulse_en(3'd6, 8'h66);
        pulse_en(3'd7, 8'h77);
        pulse_en(3'd4, 8'hFF); // len=3, но байты 1..3 не записаны
        pulse_done();
        check_out(2'd3, 8'h11, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T2 intype 5..7 ignored");
        tick();

        // inbyte[7:2] = 1, младшие 2 бита = 0 -> len=0, out1..3 маскируются.
        pulse_en(3'd4, 8'hFC);
        pulse_en(3'd0, 8'h21);
        pulse_en(3'd1, 8'h22);
        pulse_done();
        check_out(2'd0, 8'h21, 8'h00, 8'h00, 8'h00, 1'b1, 8'h01,
                  "T2 outL low bits");
        tick();

        pulse_en(3'd4, 8'hFE); // len-1 = 2 (3 байта)
        pulse_en(3'd0, 8'h31);
        pulse_en(3'd1, 8'h32);
        pulse_en(3'd2, 8'h33);
        pulse_en(3'd3, 8'h34);
        pulse_done();
        check_out(2'd2, 8'h31, 8'h32, 8'h33, 8'h00, 1'b1, 8'h02,
                  "T2 outL low bits len3");
        tick();

        // ------------------------------------------------------------------
        // T3: en и done в одном такте; done без en.
        // ------------------------------------------------------------------
        do_reset();
        pulse_en(3'd4, 8'h02);
        pulse_en(3'd0, 8'h11);
        pulse_en(3'd1, 8'h22);
        en     = 1'b1;
        done   = 1'b1;
        intype = 3'd2;
        inbyte = 8'h33;
        tick();
        idle_inputs();
        check_out(2'd2, 8'h11, 8'h22, 8'h33, 8'h00, 1'b1, 8'h00,
                  "T3 en+done same cycle");
        tick();
        check_out(2'd2, 8'h11, 8'h22, 8'h33, 8'h00, 1'b0, 8'h00,
                  "T3 wr is one cycle");
        tick();

        // en с intype=4 и done в одном такте обновляют длину.
        pulse_en(3'd0, 8'h41);
        pulse_en(3'd1, 8'h42);
        pulse_en(3'd2, 8'h43);
        pulse_en(3'd3, 8'h44);
        en     = 1'b1;
        done   = 1'b1;
        intype = 3'd4;
        inbyte = 8'h03;
        tick();
        idle_inputs();
        check_out(2'd3, 8'h41, 8'h42, 8'h43, 8'h44, 1'b1, 8'h01,
                  "T3 en len + done same cycle");
        tick();

        // done без en: пустой ключ (len=0, все байты 0).
        do_reset();
        pulse_done();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T3 done without en");
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T3 done without en hold");

        // ------------------------------------------------------------------
        // T4: подача en каждый такт без пузырей и удержание результата.
        // ------------------------------------------------------------------
        do_reset();
        en = 1'b1;
        intype = 3'd4; inbyte = 8'h02; tick();
        intype = 3'd0; inbyte = 8'h71; tick();
        intype = 3'd1; inbyte = 8'h72; tick();
        intype = 3'd2; inbyte = 8'h73; tick();
        intype = 3'd3; inbyte = 8'h74; tick();
        idle_inputs();
        pulse_done();
        check_out(2'd2, 8'h71, 8'h72, 8'h73, 8'h00, 1'b1, 8'h00,
                  "T4 back-to-back en");
        tick();
        check_out(2'd2, 8'h71, 8'h72, 8'h73, 8'h00, 1'b0, 8'h00,
                  "T4 hold 1");
        tick();
        check_out(2'd2, 8'h71, 8'h72, 8'h73, 8'h00, 1'b0, 8'h00,
                  "T4 hold 2");

        // ------------------------------------------------------------------
        // T5: адреса 0..63 и заворот 63 -> 0.
        // ------------------------------------------------------------------
        do_reset();
        for (i = 0; i < 64; i = i + 1) begin
            pulse_en(3'd4, 8'h00);
            pulse_en(3'd0, i[7:0]);
            pulse_done();
            check_out(2'd0, i[7:0], 8'h00, 8'h00, 8'h00, 1'b1, i[7:0],
                      $sformatf("T5 key %0d", i));
            tick();
            check_out(2'd0, i[7:0], 8'h00, 8'h00, 8'h00, 1'b0, i[7:0],
                      $sformatf("T5 hold %0d", i));
        end
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'hEE);
        pulse_done();
        check_out(2'd0, 8'hEE, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T5 addr wrap 63->0");
        tick();

        // ------------------------------------------------------------------
        // T6: rst в середине ключа и в такте wr=1.
        // ------------------------------------------------------------------
        do_reset();
        pulse_en(3'd4, 8'h03);
        pulse_en(3'd0, 8'hDE);
        pulse_en(3'd1, 8'hAD);
        rst = 1'b1;
        tick();
        rst = 1'b0;
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T6 rst mid key");
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h12);
        pulse_done();
        check_out(2'd0, 8'h12, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T6 key after rst");
        tick();
        check_out(2'd0, 8'h12, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T6 hold after rst");

        // rst в такте, когда wr=1.
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h34);
        pulse_done();
        if (wr !== 1'b1)
            fail("T6 wr not asserted before rst");
        rst = 1'b1;
        tick();
        rst = 1'b0;
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T6 rst during wr");

        // ------------------------------------------------------------------
        // T7: done=1 два такта подряд — два завершения ключей.
        // ------------------------------------------------------------------
        do_reset();
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h33);
        done = 1'b1;
        tick();
        check_out(2'd0, 8'h33, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T7 done cycle 1");
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b1, 8'h01,
                  "T7 done cycle 2");
        done = 1'b0;
        tick();
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h01,
                  "T7 done release");

        // ------------------------------------------------------------------
        // T8: clr сбрасывает ключ/адрес/выходы и стартует с адреса 0.
        // ------------------------------------------------------------------
        do_reset();
        pulse_en(3'd4, 8'h03);
        pulse_en(3'd0, 8'hDE);
        clr = 1'b1;
        tick();
        clr = 1'b0;
        check_out(2'd0, 8'h00, 8'h00, 8'h00, 8'h00, 1'b0, 8'h00,
                  "T8 clr mid key");
        pulse_en(3'd4, 8'h00);
        pulse_en(3'd0, 8'h42);
        pulse_done();
        check_out(2'd0, 8'h42, 8'h00, 8'h00, 8'h00, 1'b1, 8'h00,
                  "T8 key after clr");
        tick();

        // Финальные пустые такты.
        idle_inputs();
        rst = 1'b1;
        repeat (2) tick();

        $display("[INFO] TEST PASSED");
        $finish;
    end

endmodule
