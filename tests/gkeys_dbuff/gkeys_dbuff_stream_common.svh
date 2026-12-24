// Общее тело TB реального потока GKeys для DUT gkeys_dbuff.
// Подключается внутри tests/gkeys_dbuff/gkeys_dbuff_<example>_tb.sv;
// обёртка задаёт макросы TB_NAME / TB_MODULE / TB_VCD / BIN_PATH.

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

    logic        we_a;
    logic [8:0]  addr_a;
    logic [15:0] wdata_a;

    logic [15:0] shadow [0:511];
    integer      mon_n;
    logic [8:0]  mon_addr [0:1023];

    localparam integer LOAD_WORDS = 64;

    integer fd;
    integer rbytes;
    integer i;
    integer nwords;
    integer total_bits;
    integer pos;
    integer step;
    integer nbits;
    integer crossings;
    logic [7:0]  bin [0:1023];
    logic [15:0] hdr;
    logic [7:0]  exp_keys;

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
        $dumpfile(`TB_VCD);
        $dumpvars(0, `TB_MODULE);
    end

    // Watchdog
    initial begin
        #5000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    // Журнал запросов чтения RAM по фронту clk.
    always @(posedge clk) begin
        if (rst) begin
            mon_n = 0;
        end else if (re_b === 1'b1) begin
            if (mon_n < 1024)
                mon_addr[mon_n] = addr_b;
            mon_n = mon_n + 1;
        end
    end

    task automatic fail(input string msg);
        begin
            $display("[ERROR] %s: %s", `TB_NAME, msg);
            $fatal(1, "TEST FAILED");
        end
    endtask

    function automatic [7:0] golden_databyte(input integer bitpos);
        integer k;
        integer g;
        integer wi;
        reg     bitv;
        begin
            for (k = 0; k < 8; k = k + 1) begin
                g  = bitpos + k;
                wi = 1 + (g / 16);
                if (wi < 512)
                    bitv = shadow[wi][15 - (g % 16)];
                else
                    bitv = 1'b0;
                golden_databyte[7 - k] = bitv;
            end
        end
    endfunction

    function automatic [7:0] golden_keyscnt(input [15:0] hdr_raw);
        begin
            if (|hdr_raw[15:6])
                golden_keyscnt = 8'hFF;
            else
                golden_keyscnt = {2'b00, hdr_raw[5:0]} + 8'd1;
        end
    endfunction

    task automatic clear_shadow;
        begin
            for (i = 0; i < 512; i = i + 1)
                shadow[i] = 16'd0;
        end
    endtask

    // Загрузить первые nwords слов shadow в RAM через порт A, удерживая rst.
    task automatic reset_and_program(input integer nwrite);
        integer j;
        begin
            rst           = 1'b1;
            skip_bits_en  = 1'b0;
            skip_bits_cnt = 3'd0;
            we_a          = 1'b0;
            addr_a        = 9'd0;
            wdata_a       = 16'd0;
            for (j = 0; j < nwrite; j = j + 1) begin
                we_a    = 1'b1;
                addr_a  = j[8:0];
                wdata_a = shadow[j];
                @(posedge clk); #1;
            end
            we_a    = 1'b0;
            addr_a  = 9'd0;
            wdata_a = 16'd0;

            if (re_b !== 1'b0 || keyscnt !== 8'h00 ||
                databyte !== 8'h00)
                fail("reset: outputs not reset while rst=1");

            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task automatic check_read_log(input integer exp_n);
        integer j;
        begin
            if (mon_n !== exp_n)
                fail($sformatf("read count=%0d expected=%0d",
                               mon_n, exp_n));
            for (j = 0; j < exp_n; j = j + 1) begin
                if (mon_addr[j] !== j[8:0])
                    fail($sformatf("read[%0d] addr=%0d expected=%0d",
                                   j, mon_addr[j], j[8:0]));
            end
        end
    endtask

    task automatic wait_ready;
        integer guard;
        begin
            guard = 0;
            while (keyscnt === 8'h00) begin
                if (databyte !== 8'h00)
                    fail("databyte nonzero before ready");
                @(posedge clk); #1;
                guard = guard + 1;
                if (guard > 30)
                    fail("timeout waiting keyscnt");
            end
            if (keyscnt !== exp_keys)
                fail($sformatf("keyscnt=%02x expected=%02x",
                               keyscnt, exp_keys));
            if (databyte !== golden_databyte(0))
                fail($sformatf("databyte[0]=%02x expected=%02x",
                               databyte, golden_databyte(0)));
        end
    endtask

    task automatic check_hold(input integer bitpos);
        begin
            if (keyscnt !== exp_keys)
                fail($sformatf("keyscnt=%02x exp=%02x",
                               keyscnt, exp_keys));
            if (databyte !== golden_databyte(bitpos))
                fail($sformatf("databyte[pos=%0d]=%02x exp=%02x",
                               bitpos, databyte, golden_databyte(bitpos)));
        end
    endtask

    initial begin
        #1;
        for (i = 0; i < 1024; i = i + 1)
            bin[i] = 8'h00;
        fd = $fopen(`BIN_PATH, "rb");
        if (fd == 0)
            fail($sformatf("cannot open %s", `BIN_PATH));
        rbytes = $fread(bin, fd);
        $fclose(fd);
        if (rbytes <= 2 || rbytes > 512)
            fail($sformatf("bad file size %0d", rbytes));

        clear_shadow();
        nwords = (rbytes + 1) / 2;
        if (nwords > LOAD_WORDS)
            fail($sformatf("stream too long (%0d words)", nwords));
        for (i = 0; i < nwords; i = i + 1) begin
            shadow[i][15:8] = bin[2 * i];
            if ((2 * i + 1) < rbytes)
                shadow[i][7:0] = bin[2 * i + 1];
            else
                shadow[i][7:0] = 8'h00;
        end

        hdr        = {bin[0], bin[1]};
        exp_keys   = golden_keyscnt(hdr);
        total_bits = (rbytes - 2) * 8;

        // Проход 1: непрерывный сдвиг на 1 бит, проверка каждого
        // положения окна (включая все пересечения границ слов).
        reset_and_program(LOAD_WORDS);
        wait_ready();
        pos = 0;
        skip_bits_en  = 1'b1;
        skip_bits_cnt = 3'd0;
        for (step = 0; step < total_bits; step = step + 1) begin
            @(posedge clk); #1;
            pos = pos + 1;
            if (databyte !== golden_databyte(pos))
                fail($sformatf("A: pos=%0d databyte=%02x exp=%02x",
                               pos, databyte, golden_databyte(pos)));
        end
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;

        // Последнее пересечение могло запросить предзагрузку на
        // следующем такте; ждём такт и проверяем журнал.
        @(posedge clk); #1;
        crossings = pos / 16;
        check_read_log(4 + crossings);

        // Удержание после простоя.
        repeat (5) @(posedge clk); #1;
        check_read_log(4 + crossings);
        check_hold(pos);
        $display("  fast/1-bit: %0d bytes, %0d bits OK", rbytes, total_bits);

        // Проход 2: смешанные ширины 1..8, непрерывный сдвиг.
        reset_and_program(LOAD_WORDS);
        wait_ready();
        pos  = 0;
        step = 0;
        skip_bits_en = 1'b1;
        while (pos < total_bits && step < 200) begin
            case (step % 8)
                0: skip_bits_cnt = 3'd7; // 8
                1: skip_bits_cnt = 3'd4; // 5
                2: skip_bits_cnt = 3'd1; // 2
                3: skip_bits_cnt = 3'd6; // 7
                4: skip_bits_cnt = 3'd0; // 1
                5: skip_bits_cnt = 3'd3; // 4
                6: skip_bits_cnt = 3'd5; // 6
                default: skip_bits_cnt = 3'd2; // 3
            endcase
            nbits = skip_bits_cnt + 1;
            @(posedge clk); #1;
            pos = pos + nbits;
            if (databyte !== golden_databyte(pos))
                fail($sformatf("B: step=%0d pos=%0d databyte=%02x exp=%02x",
                               step, pos, databyte, golden_databyte(pos)));
            step = step + 1;
        end
        if (pos < total_bits)
            fail($sformatf("mixed pass incomplete pos=%0d total=%0d",
                           pos, total_bits));
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;
        @(posedge clk); #1;
        crossings = pos / 16;
        check_read_log(4 + crossings);
        repeat (5) @(posedge clk); #1;
        check_hold(pos);
        check_read_log(4 + crossings);
        $display("  mixed/1..8-bit: %0d bits OK", pos);

        rst           = 1'b1;
        skip_bits_en  = 1'b0;
        skip_bits_cnt = 3'd0;
        we_a          = 1'b0;
        repeat (10) @(posedge clk); #1;

        $display("%s: TEST PASSED", `TB_NAME);
        $finish;
    end
