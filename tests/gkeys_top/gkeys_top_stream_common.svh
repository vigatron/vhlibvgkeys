// Общее тело TB реального потока GKeys для top DUT gkeys_top.
// Подключается внутри tests/gkeys_top/gkeys_top_<example>_tb.sv;
// обёртка задаёт STREAM_ID, BIN_PATH и макросы TB_NAME / TB_MODULE / TB_VCD.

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

    initial begin
        clk     = 1'b0;
        rst     = 1'b1;
        clr     = 1'b0;
        we_a    = 1'b0;
        addr_a  = 9'd0;
        wdata_a = 16'd0;
        rd_en   = 1'b0;
        rd_addr = 8'h00;
    end

    always #5 clk = ~clk;

    initial begin
        $dumpfile(`TB_VCD);
        $dumpvars(0, `TB_MODULE);
    end

    initial begin
        #5000000;
        $display("[ERROR] Testbench timeout!");
        $fatal(1, "TEST FAILED");
    end

    task automatic fail(input string msg);
        begin
            $display("[ERROR] %s: %s", `TB_NAME, msg);
            $fatal(1, "TEST FAILED");
        end
    endtask

    logic [7:0]  stream_mem [0:1023];
    integer      stream_nbytes;
    integer      stream_nwords;
    integer      exp_nkeys;
    integer      exp_used_bits;
    integer      exp_total_bits;
    logic [35:0] exp_word [0:63];

    task automatic load_bin;
        integer fd;
        integer r;
        begin
            fd = $fopen(BIN_PATH, "rb");
            if (fd == 0)
                fail($sformatf("cannot open %s", BIN_PATH));
            r = $fread(stream_mem, fd);
            $fclose(fd);
            if (r <= 2 || r > 512)
                fail($sformatf("bad read size %0d from %s", r, BIN_PATH));
            stream_nbytes = r;
            stream_nwords = (r + 1) / 2;
        end
    endtask

    task automatic load_expected;
        integer fd;
        integer r;
        integer line_no;
        integer sid;
        integer idx;
        logic [127:0] w;
        begin
            exp_nkeys = 0;
            exp_used_bits = 0;
            exp_total_bits = 0;
            for (line_no = 0; line_no < 64; line_no = line_no + 1)
                exp_word[line_no] = 36'd0;
            fd = $fopen("scripts/gkeys/istream_examples.hex", "r");
            if (fd == 0)
                fail("cannot open scripts/gkeys/istream_examples.hex");
            r = $fscanf(fd, "%h", w);
            while (r == 1) begin
                sid = (w >> 125) & 3;
                if (sid == STREAM_ID) begin
                    if (w[127]) begin
                        exp_nkeys = (w >> 113) & 12'hFFF;
                        exp_used_bits = (w >> 100) & 13'h1FFF;
                        exp_total_bits = (w >> 87) & 13'h1FFF;
                    end else begin
                        idx = (w >> 117) & 8'hFF;
                        if (idx < 64)
                            exp_word[idx] = (w >> 56) & 36'hFFFFFFFFF;
                    end
                end
                r = $fscanf(fd, "%h", w);
            end
            $fclose(fd);
            if (exp_nkeys <= 0)
                fail($sformatf("no expected vectors for stream_id=%0d",
                               STREAM_ID));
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
            if (busy !== 1'b0 || done !== 1'b0 || error !== 1'b0 ||
                err_code !== 2'd0)
                fail("outputs not reset");
        end
    endtask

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
            if (busy !== 1'b1 || done !== 1'b0 || error !== 1'b0 ||
                err_code !== 2'd0)
                fail("clr start status");
        end
    endtask

    task automatic wait_done(input string tag);
        integer c;
        logic fin;
        begin
            c = 0;
            fin = (done === 1'b1) || (error === 1'b1);
            while (!fin && (c < 30000)) begin
                if (busy !== 1'b1)
                    fail($sformatf("%s: busy dropped before done/error", tag));
                @(posedge clk); #1;
                c = c + 1;
                fin = (done === 1'b1) || (error === 1'b1);
            end
            if (!fin)
                fail($sformatf("%s: timeout waiting done/error", tag));
            if (done !== 1'b1 || busy !== 1'b0 || error !== 1'b0 ||
                err_code !== 2'd0)
                fail($sformatf("%s: status done=%b busy=%b error=%b code=%0d",
                               tag, done, busy, error, err_code));
            @(posedge clk); #1;
            if (done !== 1'b0 || busy !== 1'b0 || error !== 1'b0)
                fail($sformatf("%s: done longer than 1 cycle", tag));
        end
    endtask

    task automatic check_word_format(input [35:0] w,
                                     input string tag, input integer k);
        logic [3:0] klen;
        begin
            klen = w[35:32];
            if (klen > 4'd3)
                fail($sformatf("%s: word[%0d] bad klen=%0d", tag, k, klen));
            case (klen)
                4'd0: if (w[23:0] !== 24'd0)
                    fail($sformatf("%s: word[%0d] unused bytes not zero",
                                   tag, k));
                4'd1: if (w[15:0] !== 16'd0)
                    fail($sformatf("%s: word[%0d] unused bytes not zero",
                                   tag, k));
                4'd2: if (w[7:0] !== 8'd0)
                    fail($sformatf("%s: word[%0d] unused byte not zero",
                                   tag, k));
                default: ;
            endcase
        end
    endtask

    task automatic check_table(input string tag);
        integer k;
        begin
            for (k = 0; k < exp_nkeys; k = k + 1) begin
                rd_en   = 1'b1;
                rd_addr = k[7:0];
                @(posedge clk); #1;
                if (rd_data !== exp_word[k])
                    fail($sformatf("%s: word[%0d]=0x%09x exp=0x%09x",
                                   tag, k, rd_data, exp_word[k]));
                check_word_format(rd_data, tag, k);
                rd_en   = 1'b0;
                rd_addr = 8'hFF;
                @(posedge clk); #1;
                if (rd_data !== exp_word[k])
                    fail($sformatf("%s: hold word[%0d]=0x%09x exp=0x%09x",
                                   tag, k, rd_data, exp_word[k]));
            end
            rd_en   = 1'b0;
            rd_addr = 8'h00;
        end
    endtask

    task automatic run_stream(input string tag);
        logic [15:0] hdr_raw;
        begin
            do_reset;
            load_bin;
            load_expected;
            hdr_raw = {stream_mem[0], stream_mem[1]};
            if ((hdr_raw + 1) != exp_nkeys)
                fail($sformatf("%s: key_count=%0d from bin, exp=%0d",
                               tag, hdr_raw + 1, exp_nkeys));
            if (exp_total_bits != stream_nbytes * 8)
                fail($sformatf("%s: total_bits=%0d, bin bits=%0d",
                               tag, exp_total_bits, stream_nbytes * 8));
            if (exp_used_bits > exp_total_bits)
                fail($sformatf("%s: used_bits=%0d > total_bits=%0d",
                               tag, exp_used_bits, exp_total_bits));
            program_stream;
            start_clr;
            wait_done(tag);
            check_table(tag);
            $display("  %s: %0d keys, %0d bits used / %0d total OK",
                     tag, exp_nkeys, exp_used_bits, exp_total_bits);
        end
    endtask

    initial begin
        #1;
        run_stream("run1");
        run_stream("run2/reload");
        rst     = 1'b0;
        clr     = 1'b0;
        we_a    = 1'b0;
        rd_en   = 1'b0;
        rd_addr = 8'h00;
        repeat (10) @(posedge clk);
        $display("%s: TEST PASSED", `TB_NAME);
        $finish;
    end
