module terminal_screen (
    input wire clk, reset, uart_rx, ps2_clk, ps2_data,
    output wire uart_tx,
    input wire [9:0] cx, cy,
    output wire [23:0] rgb
);
    wire [7:0] key, rx;
    wire key_valid, rx_valid, tx_ready, ready;
    wire identify;
    reg [1:0] reply_index = 0;
    wire replying = reply_index != 0;
    wire [7:0] reply_byte = reply_index == 1 ? 8'h1b : reply_index == 2 ? "/" : "K";
    always @(posedge clk) begin
        if (reset) reply_index <= 0;
        else if (replying && tx_ready) reply_index <= reply_index + 1'b1;
        else if (identify && !replying) reply_index <= 1;
    end
    wire take_key = key_valid && tx_ready && ready && !replying && !identify;
    wire take_rx = rx_valid && !take_key && ready;
    keyboard keyboard_decoder(.clk(clk), .reset(reset), .ps2_clk(ps2_clk),
        .ps2_data(ps2_data), .data(key), .valid(key_valid), .ready(take_key));

    reg [1:0] rx_sync = 2'b11;
    always @(posedge clk) rx_sync <= {rx_sync[0], uart_rx};
    vt52_8251_uart uart(.clk(clk), .rst_n(!reset),
        .tx_char_length(2'b11), .tx_stop_bits(2'b00), .tx_parity_mode(2'b00),
        .rx_char_length(2'b11), .rx_stop_bits(2'b00), .rx_parity_mode(2'b00),
        .tx_baud_div(16'd233), .rx_baud_div(16'd233),
        .tx_data(replying ? reply_byte : key), .tx_load(take_key || (replying && tx_ready)), .tx_ready(tx_ready), .serial_out(uart_tx),
        .rx_data(rx), .rx_read(take_rx), .rx_ready(rx_valid), .serial_in(rx_sync[1]));

    wire [10:0] write_addr;
    wire [7:0] write_char;
    wire write_en, scroll, reverse_scroll, cursor_write;
    wire [6:0] cursor_x;
    wire [4:0] cursor_y;
    reg clearing = 1, scroll_done = 0;
    command_handler commands(.clk(clk), .reset(reset), .data(take_key ? key : rx),
        .valid(take_key || take_rx), .from_uart(!take_key), .ready(ready),
        .buffer_scroll(scroll), .scroll_reverse(reverse_scroll), .identify(identify),
        .scroll_busy(clearing), .scroll_done(scroll_done),
        .buffer_write_char(write_char), .buffer_write_addr(write_addr),
        .buffer_write_enable(write_en), .new_cursor_x(cursor_x), .new_cursor_y(cursor_y),
        .new_cursor_wen(cursor_write));

    // Rotate the logical origin by a row. Only the newly exposed line needs clearing.
    function automatic [10:0] physical(input [10:0] origin, input [10:0] offset);
        reg [11:0] sum;
        begin
            sum = {1'b0, origin} + offset;
            physical = sum >= 1920 ? sum - 1920 : sum;
        end
    endfunction
    reg [10:0] origin = 0, clear_addr = 0, remaining = 1920;
    wire [10:0] next_origin = physical(origin, reverse_scroll ? 11'd1840 : 11'd80);
    reg [7:0] cells [0:1919];
    always @(posedge clk) begin
        scroll_done <= 0;
        if (reset) begin
            origin <= 0;
            clear_addr <= 0;
            remaining <= 1920;
            clearing <= 1;
        end else if (clearing) begin
            remaining <= remaining - 1'b1;
            clear_addr <= clear_addr + 1'b1;
            if (remaining == 1) begin
                clearing <= 0;
                scroll_done <= 1;
            end
        end else if (scroll) begin
            origin <= next_origin;
            clear_addr <= reverse_scroll ? next_origin : origin;
            remaining <= 80;
            clearing <= 1;
        end
    end
    always @(posedge clk)
        if (!reset && (clearing || write_en))
            cells[clearing ? clear_addr : physical(origin,write_addr)] <= clearing ? 8'h20 : write_char;

    // 80 columns of 8 pixels and 24 rows of 16 scanlines inside 720x480.
    // Prefetch two clocks ahead for the synchronous character and glyph memories.
    wire [9:0] x = cx + 2 - 40;
    wire [9:0] y = cy - 48;
    wire [6:0] col = x[9:3];
    wire [4:0] row = y[8:4];
    wire visible = x < 640 && y < 384;
    reg [7:0] font [0:1023];
    initial $readmemb("mem/vt52_rom.bin",font);
    reg [7:0] character, glyph;
    reg [2:0] glyph_row, bit1, bit2;
    reg visible1, visible2, cursor1, cursor2;
    reg [5:0] blink = 0;
    always @(posedge clk) begin
        if (reset || cursor_write) blink <= 0;
        else if (cx == 0 && cy == 480) blink <= blink + 1'b1;
        character <= cells[visible ? physical(origin, row * 11'd80 + col) : 0];
        glyph_row <= y[3:1];
        glyph <= font[{character[6:0],glyph_row}];
        bit1 <= ~x[2:0];
        bit2 <= bit1;
        visible1 <= visible;
        visible2 <= visible1;
        cursor1 <= col == cursor_x && row == cursor_y && !blink[5];
        cursor2 <= cursor1;
    end
    assign rgb = visible2 && (glyph[bit2] ^ cursor2) ? 24'h78ff90 : 24'h000000;
endmodule
