`timescale 1ns/1ps

// ===========================================================================
// dport_ram_1024x8_tb — проверка DPORT_RAM_1024x8 (1024 x 8).
//
// Проверяется:
//   * запись через порт A и чтение через порт B;
//   * латентность чтения 1 такт и сохранение rdata_b при re_b=0;
//   * we_a=0 не изменяет память;
//   * одновременная запись (A) и чтение (B) по разным адресам;
//   * граничные адреса 0, 1, 511, 512, 1022, 1023 и сохранность соседних слов;
//   * полный проход по всем 1024 адресам;
//   * отсутствие X на rdata_b после записи.
// Коллизия A/B по одному адресу не проверяется (не определена требованиями).
// DUT: src/bram/dport_ram_1024x8.v. TB: SystemVerilog-2012.
// ===========================================================================
module dport_ram_1024x8_tb;

    logic        clk;
    logic        we_a;
    logic [9:0]  addr_a;
    logic [7:0]  wdata_a;
    logic        re_b;
    logic [9:0]  addr_b;
    wire  [7:0]  rdata_b;

    DPORT_RAM_1024x8 dut (
        .clk     (clk),
        .we_a    (we_a),
        .addr_a  (addr_a),
        .wdata_a (wdata_a),
        .re_b    (re_b),
        .addr_b  (addr_b),
        .rdata_b (rdata_b)
    );

    function automatic [7:0] pat(input [9:0] a);
        pat = a[7:0] ^ 8'h5A;
    endfunction

    function automatic [7:0] pat2(input [9:0] a);
        pat2 = ~pat(a);
    endfunction

    task automatic check_b(input [7:0] exp, input string name);
        if (rdata_b !== exp) begin
            $display("[ERROR] %s: rdata_b=0x%02x, expected 0x%02x",
                     name, rdata_b, exp);
            $fatal(1, "TEST FAILED");
        end
    endtask

    task automatic write_a(input [9:0] a, input [7:0] d);
        begin
            we_a    = 1'b1;
            addr_a  = a;
            wdata_a = d;
            @(posedge clk); #1;
            we_a    = 1'b0;
            addr_a  = 10'd0;
            wdata_a = 8'd0;
        end
    endtask

    task automatic read_check(input [9:0] a, input [7:0] exp, input string name);
        begin
            re_b   = 1'b1;
            addr_b = a;
            @(posedge clk); #1;
            if (rdata_b !== exp) begin
                $display("[ERROR] %s: addr=%0d rdata_b=0x%02x expected=0x%02x",
                         name, a, rdata_b, exp);
                $fatal(1, "TEST FAILED");
            end
            re_b = 1'b0;
        end
    endtask

    integer i;

    initial begin
        clk     = 1'b0;
        we_a    = 1'b0;
        addr_a  = 10'd0;
        wdata_a = 8'd0;
        re_b    = 1'b0;
        addr_b  = 10'd0;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/dport_ram_1024x8_tb.vcd");
        $dumpvars(0, dport_ram_1024x8_tb);
    end

    // Watchdog
    initial begin
        #5000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    initial begin
        // Пауза после снятия сброса (у DUT сброса нет)
        repeat (10) @(posedge clk);
        #1;

        // T1: запись через A -> чтение через B, проверка отсутствия X
        write_a(10'h010, pat(10'h010));
        re_b   = 1'b1;
        addr_b = 10'h010;
        @(posedge clk); #1;
        check_b(pat(10'h010), "T1 write A -> read B");
        if (^rdata_b === 1'bx) begin
            $display("[ERROR] T1 rdata_b contains X: 0x%02x", rdata_b);
            $fatal(1, "TEST FAILED");
        end

        // T2: латентность чтения 1 такт
        write_a(10'h011, pat(10'h011));
        re_b   = 1'b1;
        addr_b = 10'h011;
        #1;
        check_b(pat(10'h010), "T2 latency: rdata_b changed before posedge");
        @(posedge clk); #1;
        check_b(pat(10'h011), "T2 latency: rdata_b not updated after 1 clock");

        // T3: re_b=0 сохраняет rdata_b
        re_b   = 1'b0;
        addr_b = 10'h000;
        @(posedge clk); #1;
        check_b(pat(10'h011), "T3 hold re_b=0 cycle 1");
        @(posedge clk); #1;
        check_b(pat(10'h011), "T3 hold re_b=0 cycle 2");

        // T4: we_a=0 не изменяет память
        write_a(10'h120, pat(10'h120));
        we_a    = 1'b0;
        addr_a  = 10'h120;
        wdata_a = ~pat(10'h120);
        @(posedge clk); #1;
        @(posedge clk); #1;
        read_check(10'h120, pat(10'h120), "T4 we_a=0 no write");

        // T5: граничные адреса и сохранность соседних слов
        write_a(10'd0,    pat(10'd0));
        write_a(10'd1,    pat(10'd1));
        write_a(10'd2,    pat(10'd2));
        write_a(10'd511,  pat(10'd511));
        write_a(10'd512,  pat(10'd512));
        write_a(10'd513,  pat(10'd513));
        write_a(10'd1022, pat(10'd1022));
        write_a(10'd1023, pat(10'd1023));

        // Перезаписываем только граничные адреса
        write_a(10'd0,    pat2(10'd0));
        write_a(10'd1,    pat2(10'd1));
        write_a(10'd511,  pat2(10'd511));
        write_a(10'd512,  pat2(10'd512));
        write_a(10'd1023, pat2(10'd1023));

        read_check(10'd0,    pat2(10'd0),    "T5 boundary addr 0");
        read_check(10'd1,    pat2(10'd1),    "T5 boundary addr 1");
        read_check(10'd511,  pat2(10'd511),  "T5 boundary addr 511");
        read_check(10'd512,  pat2(10'd512),  "T5 boundary addr 512");
        read_check(10'd1023, pat2(10'd1023), "T5 boundary addr 1023");
        read_check(10'd2,    pat(10'd2),     "T5 neighbour addr 2 intact");
        read_check(10'd513,  pat(10'd513),   "T5 neighbour addr 513 intact");
        read_check(10'd1022, pat(10'd1022),  "T5 neighbour addr 1022 intact");

        // T5b: одновременная запись A и чтение B по разным адресам
        write_a(10'h040, pat(10'h040));
        write_a(10'h140, pat(10'h140));
        we_a    = 1'b1;
        addr_a  = 10'h041;
        wdata_a = pat(10'h041);
        re_b    = 1'b1;
        addr_b  = 10'h140;
        @(posedge clk); #1;
        check_b(pat(10'h140), "T5b simultaneous A write / B read");
        we_a   = 1'b0;
        re_b   = 1'b0;
        read_check(10'h041, pat(10'h041), "T5b simultaneous A write landed");

        // T6: полный проход по всем 1024 адресам (потоковая запись)
        for (i = 0; i < 1024; i = i + 1) begin
            we_a    = 1'b1;
            addr_a  = i[9:0];
            wdata_a = pat(i[9:0]);
            @(posedge clk); #1;
        end
        we_a    = 1'b0;
        addr_a  = 10'd0;
        wdata_a = 8'd0;

        // Потоковое чтение всех 1024 адресов
        re_b   = 1'b1;
        addr_b = 10'd0;
        @(posedge clk); #1;
        for (i = 0; i < 1024; i = i + 1) begin
            check_b(pat(i[9:0]), $sformatf("T6 full read addr %0d", i));
            if (i < 1023) begin
                addr_b = i[9:0] + 10'd1;
            end
            @(posedge clk); #1;
        end
        re_b = 1'b0;

        // Финальные пустые такты
        we_a   = 1'b0;
        re_b   = 1'b0;
        addr_a = 10'd0;
        addr_b = 10'd0;
        repeat (10) @(posedge clk);
        #1;

        $display("[INFO] TEST PASSED");
        $finish;
    end

endmodule
