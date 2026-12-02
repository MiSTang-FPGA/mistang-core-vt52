module vt52_top (
    input wire sys_clk, s1, s2, uart_rx, ps2_clk, ps2_data,
    output wire uart_tx, tmds_clk_p, tmds_clk_n,
    output wire [2:0] tmds_d_p, tmds_d_n,
    output wire flash_cs_n, flash_clk, flash_mosi,
    inout wire reconfig_n
);
    wire clk_p, clk_p5, locked;
    rPLL #(.FCLKIN("27.0"), .IDIV_SEL(0), .FBDIV_SEL(4), .ODIV_SEL(4))
        pll(.CLKIN(sys_clk), .CLKOUT(clk_p5), .LOCK(locked), .RESET(1'b0),
            .RESET_P(1'b0), .CLKFB(1'b0), .FBDSEL(6'b0), .IDSEL(6'b0),
            .ODSEL(6'b0), .PSDA(4'b0), .DUTYDA(4'b0), .FDLY(4'b0));
    CLKDIV #(.DIV_MODE("5")) u_div5(.CLKOUT(clk_p), .HCLKIN(clk_p5), .RESETN(locked), .CALIB(1'b0));
    reg [3:0] reset_pipe = 0;
    always @(posedge clk_p or negedge locked)
        if (!locked) reset_pipe <= 0;
        else reset_pipe <= {reset_pipe[2:0],1'b1};
    wire reset = !reset_pipe[3];
    wire [9:0] cx, cy;
    wire [23:0] rgb;
    terminal_screen screen(.*,.clk(clk_p));
    wire [2:0] tmds;
    wire tmds_clock;
    wire [15:0] silence [1:0];
    assign silence[0] = 0;
    assign silence[1] = 0;
    hdmi #(.VIDEO_ID_CODE(2), .DVI_OUTPUT(1)) video(.clk_pixel_x5(clk_p5),
        .clk_pixel(clk_p), .reset(reset), .clk_audio(1'b0), .rgb(rgb),
        .audio_sample_word(silence), .tmds(tmds), .tmds_clock(tmds_clock), .cx(cx), .cy(cy));
    TLVDS_OBUF buffers [3:0](.I({tmds_clock,tmds}), .O({tmds_clk_p,tmds_d_p}),
        .OB({tmds_clk_n,tmds_d_n}));
    mistang_return launcher(.clk(sys_clk), .btn_a(s1), .btn_b(s2), .fl_cs_n_i(1'b1),
        .fl_clk_i(1'b0), .fl_mosi_i(1'b0), .flash_cs_n(flash_cs_n), .flash_clk(flash_clk),
        .flash_mosi(flash_mosi), .reconfig_n(reconfig_n), .armed());
endmodule
