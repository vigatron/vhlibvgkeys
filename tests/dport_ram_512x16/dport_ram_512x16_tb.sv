`timescale 1ns/1ps

// ===========================================================================
// dport_ram_512x16_tb — проверка DPORT_RAM_512x16 (512 x 16).
//
// Проверяется:
//   * запись через порт A и чтение через порт B;
//   * латентность чтения 1 такт и сохранение rdata_b при re_b=0;
//   * we_a=0 не изменяет память;
//   * одновременная запись (A) и чтение (B) по разным адресам;
//   * граничные адреса 0, 1, 2, 255, 256, 257, 510, 511 и сохранность
//     соседних слов;
//   * полный проход по всем 512 адресам;
//   * отсутствие X на rdata_b после записи.
// Коллизия A/B по одному адресу не проверяется (не определена требованиями).
// DUT: src/bram/dport_ram_512x16.v. TB: SystemVerilog-2012.
// ===========================================================================
module dport_ram_512x16_tb;

    logic        clk;
    logic        we_a;
    logic [8:0]  addr_a;
    logic [15:0] wdata_a;
    logic        re_b;
    logic [8:0]  addr_b;
    wire  [15:0] rdata_b;

    DPORT_RAM_512x16 dut (
        .clk     (clk),
        .we_a    (we_a),
        .addr_a  (addr_a),
        .wdata_a (wdata_a),
        .re_b    (re_b),
        .addr_b  (addr_b),
        .rdata_b (rdata_b)
    );

    function automatic [15:0] pat(input [8:0] a);
        pat = {7'b0, a} ^ 16'hA55A;
    endfunction

    function automatic [15:0] pat2(input [8:0] a);
        pat2 = ~pat(a);
    endfunction

    task automatic check_b(input [15:0] exp, input string name);
        if (rdata_b !== exp) begin
            $display("[ERROR] %s: rdata_b=0x%04x, expected 0x%04x",
                     name, rdata_b, exp);
            $fatal(1, "TEST FAILED");
        end
    endtask

    task automatic write_a(input [8:0] a, input [15:0] d);
        begin
            we_a    = 1'b1;
            addr_a  = a;
            wdata_a = d;
            @(posedge clk); #1;
            we_a    = 1'b0;
            addr_a  = 9'd0;
            wdata_a = 16'd0;
        end
    endtask

    task automatic read_check(input [8:0] a, input [15:0] exp, input string name);
        begin
            re_b   = 1'b1;
            addr_b = a;
            @(posedge clk); #1;
            if (rdata_b !== exp) begin
                $display("[ERROR] %s: addr=%0d rdata_b=0x%04x expected=0x%04x",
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
        addr_a  = 9'd0;
        wdata_a = 16'd0;
        re_b    = 1'b0;
        addr_b  = 9'd0;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/dport_ram_512x16_tb.vcd");
        $dumpvars(0, dport_ram_512x16_tb);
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
        write_a(9'h010, pat(9'h010));
        re_b   = 1'b1;
        addr_b = 9'h010;
        @(posedge clk); #1;
        check_b(pat(9'h010), "T1 write A -> read B");
        if (^rdata_b === 1'bx) begin
            $display("[ERROR] T1 rdata_b contains X: 0x%04x", rdata_b);
            $fatal(1, "TEST FAILED");
        end

        // T2: латентность чтения 1 такт
        write_a(9'h011, pat(9'h011));
        re_b   = 1'b1;
        addr_b = 9'h011;
        #1;
        check_b(pat(9'h010), "T2 latency: rdata_b changed before posedge");
        @(posedge clk); #1;
        check_b(pat(9'h011), "T2 latency: rdata_b not updated after 1 clock");

        // T3: re_b=0 сохраняет rdata_b
        re_b   = 1'b0;
        addr_b = 9'h000;
        @(posedge clk); #1;
        check_b(pat(9'h011), "T3 hold re_b=0 cycle 1");
        @(posedge clk); #1;
        check_b(pat(9'h011), "T3 hold re_b=0 cycle 2");

        // T4: we_a=0 не изменяет память
        write_a(9'h020, pat(9'h020));
        we_a    = 1'b0;
        addr_a  = 9'h020;
        wdata_a = ~pat(9'h020);
        @(posedge clk); #1;
        @(posedge clk); #1;
        read_check(9'h020, pat(9'h020), "T4 we_a=0 no write");

        // T5: граничные адреса и сохранность соседних слов
        write_a(9'd0,   pat(9'd0));
        write_a(9'd1,   pat(9'd1));
        write_a(9'd2,   pat(9'd2));
        write_a(9'd255, pat(9'd255));
        write_a(9'd256, pat(9'd256));
        write_a(9'd257, pat(9'd257));
        write_a(9'd510, pat(9'd510));
        write_a(9'd511, pat(9'd511));

        // Перезаписываем только граничные адреса
        write_a(9'd0,   pat2(9'd0));
        write_a(9'd1,   pat2(9'd1));
        write_a(9'd255, pat2(9'd255));
        write_a(9'd256, pat2(9'd256));
        write_a(9'd511, pat2(9'd511));

        read_check(9'd0,   pat2(9'd0),   "T5 boundary addr 0");
        read_check(9'd1,   pat2(9'd1),   "T5 boundary addr 1");
        read_check(9'd255, pat2(9'd255), "T5 boundary addr 255");
        read_check(9'd256, pat2(9'd256), "T5 boundary addr 256");
        read_check(9'd511, pat2(9'd511), "T5 boundary addr 511");
        read_check(9'd2,   pat(9'd2),    "T5 neighbour addr 2 intact");
        read_check(9'd257, pat(9'd257),  "T5 neighbour addr 257 intact");
        read_check(9'd510, pat(9'd510),  "T5 neighbour addr 510 intact");

        // T5b: одновременная запись A и чтение B по разным адресам
        write_a(9'h040, pat(9'h040));
        write_a(9'h140, pat(9'h140));
        we_a    = 1'b1;
        addr_a  = 9'h041;
        wdata_a = pat(9'h041);
        re_b    = 1'b1;
        addr_b  = 9'h140;
        @(posedge clk); #1;
        check_b(pat(9'h140), "T5b simultaneous A write / B read");
        we_a   = 1'b0;
        re_b   = 1'b0;
        read_check(9'h041, pat(9'h041), "T5b simultaneous A write landed");

        // T6: полный проход по всем 512 адресам (потоковая запись)
        for (i = 0; i < 512; i = i + 1) begin
            we_a    = 1'b1;
            addr_a  = i[8:0];
            wdata_a = pat(i[8:0]);
            @(posedge clk); #1;
        end
        we_a    = 1'b0;
        addr_a  = 9'd0;
        wdata_a = 16'd0;

        // Потоковое чтение всех 512 адресов
        re_b   = 1'b1;
        addr_b = 9'd0;
        @(posedge clk); #1;
        for (i = 0; i < 512; i = i + 1) begin
            check_b(pat(i[8:0]), $sformatf("T6 full read addr %0d", i));
            if (i < 511) begin
                addr_b = i[8:0] + 9'd1;
            end
            @(posedge clk); #1;
        end
        re_b = 1'b0;

        // Финальные пустые такты
        we_a   = 1'b0;
        re_b   = 1'b0;
        addr_a = 9'd0;
        addr_b = 9'd0;
        repeat (10) @(posedge clk);
        #1;

        $display("[INFO] TEST PASSED");
        $finish;
    end

endmodule
