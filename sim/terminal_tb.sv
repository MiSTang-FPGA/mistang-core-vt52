`timescale 1ns/1ps
module terminal_tb;
    reg clk=0, reset=1, uart_rx=1, ps2_clk=1, ps2_data=1;
    reg [9:0] cx=0, cy=0;
    wire uart_tx;
    wire [23:0] rgb;
    terminal_screen dut(.*);
    always #18.5185 clk=~clk;

    task automatic serial_byte(input byte value);
        reg [9:0] frame;
        frame={1'b1,value,1'b0};
        for(int i=0;i<10;i++) begin
            uart_rx=frame[i];
            #8680.556;
        end
    endtask
    task automatic pos(input int row, col);
        serial_byte(27); serial_byte("Y"); serial_byte(32+row); serial_byte(32+col);
    endtask
    task automatic check_cell(input int row, col, input byte expected);
        integer addr;
        addr=(dut.origin+row*80+col)%1920;
        if(dut.cells[addr] !== expected)
            $fatal(1,"row %0d col %0d expected %h got %h",row,col,expected,dut.cells[addr]);
    endtask
    task automatic keycode(input byte scan);
        reg [10:0] frame;
        frame={1'b1,~^scan,scan,1'b0};
        for(int i=0;i<11;i++) begin
            ps2_data=frame[i]; #2400; ps2_clk=0; #2400; ps2_clk=1;
        end
        ps2_data=1;
    endtask
    task automatic expect_tx(input byte expected);
        reg [7:0] tx;
        @(negedge uart_tx); #13020.834;
        for(int i=0;i<8;i++) begin tx[i]=uart_tx; #8680.556; end
        if(tx !== expected || uart_tx !== 1) $fatal(1,"expected TX %h got %h",expected,tx);
    endtask
    initial begin
        #200; reset=0; repeat(1950) @(negedge clk);
        check_cell(23,79," ");
        serial_byte("A"); serial_byte("B"); check_cell(0,0,"A"); check_cell(0,1,"B");
        // Compare an asymmetric row of the first glyph with the ROM, bit for bit.
        cy=52;
        for(int i=0;i<8;i++) begin
            cx=38+i;
            repeat(2) @(negedge clk);
            if(rgb !== (dut.font[65*8+2][7-i] ? 24'h78ff90 : 0)) $fatal(1,"pixel %0d",i);
        end
        pos(3,5); serial_byte("X"); check_cell(3,5,"X");
        serial_byte(10); serial_byte("Y"); check_cell(4,6,"Y");
        pos(0,1); serial_byte(27); serial_byte("K"); repeat(100) @(negedge clk);
        check_cell(0,0,"A"); check_cell(0,1," "); check_cell(3,5,"X");
        pos(23,0); serial_byte(10); repeat(100) @(negedge clk);
        check_cell(2,5,"X"); check_cell(23,0," ");
        pos(0,0); serial_byte(27); serial_byte("I"); repeat(100) @(negedge clk);
        check_cell(0,0," "); check_cell(3,5,"X");
        pos(3,6); serial_byte(27); serial_byte("J"); repeat(2000) @(negedge clk);
        check_cell(3,5,"X"); check_cell(4,6," ");
        fork
            keycode(8'h1c);
            expect_tx("a");
        join
        check_cell(3,6,"a");
        fork
            begin serial_byte(27); serial_byte("Z"); end
            begin expect_tx(27); expect_tx("/"); expect_tx("K"); end
        join
        $display("PASS UART, cursor, erase, scroll, glyph pixels and PS/2 to UART"); $finish;
    end
    initial #10000000 $fatal(1,"timeout");
endmodule
