`timescale 1ns/1ps

// ===========================================================================
// dport_ram_256x36_tb — проверка DPORT_RAM_256x36 (256 x 36).
//
// Проверяется:
//   * запись через порт A и чтение через порт B;
//   * латентность чтения 1 такт и сохранение rdata_b при re_b=0;
//   * we_a=0 не изменяет память;
//   * граничные адреса 0, 1, 63, 64, 255 и сохранность соседних слов;
//   * полный проход по всем 256 адресам;
//   * отсутствие X на rdata_b после записи.
// Коллизия A/B по одному адресу не проверяется (не определена требованиями).
// DUT: src/bram/dport_ram_256x36.v. TB: SystemVerilog-2012.
// ===========================================================================
module dport_ram_256x36_tb;

    logic        clk;
    logic        we_a;
    logic [7:0]  addr_a;
    logic [35:0] wdata_a;
    logic        re_b;
    logic [7:0]  addr_b;
    wire  [35:0] rdata_b;

    DPORT_RAM_256x36 dut (
        .clk     (clk),
        .we_a    (we_a),
        .addr_a  (addr_a),
        .wdata_a (wdata_a),
        .re_b    (re_b),
        .addr_b  (addr_b),
        .rdata_b (rdata_b)
    );

    function automatic [35:0] pat(input [7:0] a);
        pat = { a[3:0], ~a, a, ~a, a };
    endfunction

    function automatic [35:0] pat2(input [7:0] a);
        pat2 = ~pat(a);
    endfunction

    task automatic check_b(input [35:0] exp, input string name);
        if (rdata_b !== exp) begin
            $display("[ERROR] %s: rdata_b=0x%09x, expected 0x%09x",
                     name, rdata_b, exp);
            $fatal(1, "TEST FAILED");
        end
    endtask

    task automatic write_a(input [7:0] a, input [35:0] d);
        begin
            we_a    = 1'b1;
            addr_a  = a;
            wdata_a = d;
            @(posedge clk); #1;
            we_a    = 1'b0;
            addr_a  = 8'd0;
            wdata_a = 36'd0;
        end
    endtask

    task automatic read_check(input [7:0] a, input [35:0] exp, input string name);
        begin
            re_b   = 1'b1;
            addr_b = a;
            @(posedge clk); #1;
            if (rdata_b !== exp) begin
                $display("[ERROR] %s: addr=%0d rdata_b=0x%09x expected=0x%09x",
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
        addr_a  = 8'd0;
        wdata_a = 36'd0;
        re_b    = 1'b0;
        addr_b  = 8'd0;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/dport_ram_256x36_tb.vcd");
        $dumpvars(0, dport_ram_256x36_tb);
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
        write_a(8'h10, pat(8'h10));
        re_b   = 1'b1;
        addr_b = 8'h10;
        @(posedge clk); #1;
        check_b(pat(8'h10), "T1 write A -> read B");
        if (^rdata_b === 1'bx) begin
            $display("[ERROR] T1 rdata_b contains X: 0x%09x", rdata_b);
            $fatal(1, "TEST FAILED");
        end

        // T2: латентность чтения 1 такт
        write_a(8'h11, pat(8'h11));
        re_b   = 1'b1;
        addr_b = 8'h11;
        #1;
        check_b(pat(8'h10), "T2 latency: rdata_b changed before posedge");
        @(posedge clk); #1;
        check_b(pat(8'h11), "T2 latency: rdata_b not updated after 1 clock");

        // T3: re_b=0 сохраняет rdata_b
        re_b   = 1'b0;
        addr_b = 8'h00;
        @(posedge clk); #1;
        check_b(pat(8'h11), "T3 hold re_b=0 cycle 1");
        @(posedge clk); #1;
        check_b(pat(8'h11), "T3 hold re_b=0 cycle 2");

        // T4: we_a=0 не изменяет память
        write_a(8'h20, pat(8'h20));
        we_a    = 1'b0;
        addr_a  = 8'h20;
        wdata_a = ~pat(8'h20);
        @(posedge clk); #1;
        @(posedge clk); #1;
        read_check(8'h20, pat(8'h20), "T4 we_a=0 no write");

        // T5: граничные адреса и сохранность соседних слов
        write_a(8'd0,   pat(8'd0));
        write_a(8'd1,   pat(8'd1));
        write_a(8'd2,   pat(8'd2));
        write_a(8'd63,  pat(8'd63));
        write_a(8'd64,  pat(8'd64));
        write_a(8'd65,  pat(8'd65));
        write_a(8'd254, pat(8'd254));
        write_a(8'd255, pat(8'd255));

        // Перезаписываем только граничные адреса
        write_a(8'd0,   pat2(8'd0));
        write_a(8'd1,   pat2(8'd1));
        write_a(8'd63,  pat2(8'd63));
        write_a(8'd64,  pat2(8'd64));
        write_a(8'd255, pat2(8'd255));

        read_check(8'd0,   pat2(8'd0),   "T5 boundary addr 0");
        read_check(8'd1,   pat2(8'd1),   "T5 boundary addr 1");
        read_check(8'd63,  pat2(8'd63),  "T5 boundary addr 63");
        read_check(8'd64,  pat2(8'd64),  "T5 boundary addr 64");
        read_check(8'd255, pat2(8'd255), "T5 boundary addr 255");
        read_check(8'd2,   pat(8'd2),    "T5 neighbour addr 2 intact");
        read_check(8'd65,  pat(8'd65),   "T5 neighbour addr 65 intact");
        read_check(8'd254, pat(8'd254),  "T5 neighbour addr 254 intact");

        // T6: полный проход по всем 256 адресам (потоковая запись)
        for (i = 0; i < 256; i = i + 1) begin
            we_a    = 1'b1;
            addr_a  = i[7:0];
            wdata_a = pat(i[7:0]);
            @(posedge clk); #1;
        end
        we_a    = 1'b0;
        addr_a  = 8'd0;
        wdata_a = 36'd0;

        // Потоковое чтение всех 256 адресов
        re_b   = 1'b1;
        addr_b = 8'd0;
        @(posedge clk); #1;
        for (i = 0; i < 256; i = i + 1) begin
            check_b(pat(i[7:0]), $sformatf("T6 full read addr %0d", i));
            if (i < 255) begin
                addr_b = i[7:0] + 8'd1;
            end
            @(posedge clk); #1;
        end
        re_b = 1'b0;

        // Финальные пустые такты
        we_a   = 1'b0;
        re_b   = 1'b0;
        addr_a = 8'd0;
        addr_b = 8'd0;
        repeat (10) @(posedge clk);
        #1;

        $display("[INFO] TEST PASSED");
        $finish;
    end

endmodule
