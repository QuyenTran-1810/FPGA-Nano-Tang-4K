module screen_capture_ctrl #(
    parameter CLK_FREQ = 27_000_000
)(
    input  wire clk,
    input  wire rst_n,
    input  wire key,          // nút nhấn (active low)
    output reg  freeze_en     // 1: freeze frame, 0: live
);

    // debounce ~20ms
    localparam integer CNT_MAX = CLK_FREQ / 50;

    reg key_d0, key_d1;
    reg [$clog2(CNT_MAX)-1:0] cnt;
    reg key_stable;

    // sync key
    always @(posedge clk) begin
        key_d0 <= key;
        key_d1 <= key_d0;
    end

    // debounce counter
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt        <= 0;
            key_stable <= 1'b1;
        end else if (key_d1 == key_stable) begin
            cnt <= 0;
        end else begin
            cnt <= cnt + 1'b1;
            if (cnt == CNT_MAX-1) begin
                key_stable <= key_d1;
                cnt <= 0;
            end
        end
    end

    // toggle freeze on falling edge (button press)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            freeze_en <= 1'b0;
        else if (key_stable == 1'b0 && key_d1 == 1'b1)
            freeze_en <= ~freeze_en;
    end

endmodule