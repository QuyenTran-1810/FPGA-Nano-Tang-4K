//==============================================================
// Module: logo_overlay
// Function: Overlay HCMUT logo (RGB565 ROM) onto live video
// Author  : FPGA Video System
//==============================================================

module logo_overlay #(
    parameter H_RES  = 1280,
    parameter V_RES  = 720,

    parameter LOGO_W = 64,
    parameter LOGO_H = 64,

    parameter LOGO_X = 20,   // logo position X (pixel)
    parameter LOGO_Y = 20    // logo position Y (pixel)
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire        de_in,
    input  wire        hs_in,
    input  wire        vs_in,
    input  wire [23:0] rgb_in,

    output wire        de_out,
    output wire        hs_out,
    output wire        vs_out,
    output reg  [23:0] rgb_out
);

    //----------------------------------------------------------
    // Pass-through sync signals
    //----------------------------------------------------------
    assign de_out = de_in;
    assign hs_out = hs_in;
    assign vs_out = vs_in;

    //----------------------------------------------------------
    // Pixel coordinate counter
    //----------------------------------------------------------
    reg [11:0] x_cnt;
    reg [11:0] y_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_cnt <= 12'd0;
            y_cnt <= 12'd0;
        end else if (vs_in) begin
            x_cnt <= 12'd0;
            y_cnt <= 12'd0;
        end else if (de_in) begin
            if (x_cnt == H_RES-1) begin
                x_cnt <= 12'd0;
                y_cnt <= y_cnt + 1'b1;
            end else begin
                x_cnt <= x_cnt + 1'b1;
            end
        end
    end

    //----------------------------------------------------------
    // Logo area detection
    //----------------------------------------------------------
    wire logo_area;

    assign logo_area =
        (x_cnt >= LOGO_X) && (x_cnt < LOGO_X + LOGO_W) &&
        (y_cnt >= LOGO_Y) && (y_cnt < LOGO_Y + LOGO_H);

    //----------------------------------------------------------
    // Logo ROM (RGB565)
    //----------------------------------------------------------
    localparam LOGO_SIZE = LOGO_W * LOGO_H;

    reg [15:0] logo_rom [0:LOGO_SIZE-1];

    initial begin
        $readmemh("hcmut_logo_64x64_rgb565.mem", logo_rom);
    end

    //----------------------------------------------------------
    // Logo address calculation
    //----------------------------------------------------------
    wire [$clog2(LOGO_SIZE)-1:0] logo_addr;

    assign logo_addr =
        (y_cnt - LOGO_Y) * LOGO_W +
        (x_cnt - LOGO_X);

    //----------------------------------------------------------
    // RGB565 -> RGB888 conversion
    //----------------------------------------------------------
    wire [15:0] logo_rgb565;
    wire [23:0] logo_rgb888;

    assign logo_rgb565 = logo_rom[logo_addr];

    assign logo_rgb888 = {
        logo_rgb565[15:11], 3'b000,   // R
        logo_rgb565[10:5],  2'b00,    // G
        logo_rgb565[4:0],   3'b000    // B
    };

    //----------------------------------------------------------
    // Overlay logic
    //----------------------------------------------------------
    always @(posedge clk) begin
        if (logo_area && de_in)
            rgb_out <= logo_rgb888;
        else
            rgb_out <= rgb_in;
    end

endmodule