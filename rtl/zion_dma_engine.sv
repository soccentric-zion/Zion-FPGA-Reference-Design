// zion_dma_engine.sv — deterministic word-copy BRAM DMA engine.
//
// Validates descriptor parameters (non-zero length, 4-byte alignment, and
// 33-bit overflow-safe bounds within the on-chip DMA BRAM window) and copies
// 32-bit words deterministically at 2 cycles per word (WAIT_RD -> WRITE).

`timescale 1ns / 1ps

module zion_dma_engine #(
    parameter int MEM_WORDS = 1024,
    parameter int ADDR_BITS = 10
) (
    input  logic                 clk_i,
    input  logic                 rst_n_i,
    input  logic                 start_i,
    input  logic                 clear_status_i,
    input  logic [31:0]          src_addr_i,
    input  logic [31:0]          dst_addr_i,
    input  logic [31:0]          len_bytes_i,
    output logic                 busy_o,
    output logic                 done_o,
    output logic                 error_o,
    output logic                 done_pulse_o,
    output logic                 error_pulse_o,
    output logic                 mem_rd_en_o,
    output logic [ADDR_BITS-1:0] mem_rd_addr_o,
    input  logic [31:0]          mem_rd_data_i,
    output logic                 mem_wr_en_o,
    output logic [ADDR_BITS-1:0] mem_wr_addr_o,
    output logic [31:0]          mem_wr_data_o
);

    localparam logic [32:0] MEM_BYTES = 33'(MEM_WORDS * 4);

    typedef enum logic [2:0] {
        ST_IDLE    = 3'd0,
        ST_READ    = 3'd1,
        ST_WAIT_RD = 3'd2,
        ST_WRITE   = 3'd3,
        ST_FINISH  = 3'd4
    } dma_state_e;

    dma_state_e           state_q;
    logic [ADDR_BITS-1:0] rd_ptr_q;
    logic [ADDR_BITS-1:0] wr_ptr_q;
    logic [31:0]          words_rem_q;

    logic [32:0]          src_end;
    logic [32:0]          dst_end;
    logic                 desc_valid;
    logic [ADDR_BITS-1:0] next_rd_ptr;
    logic [ADDR_BITS-1:0] next_wr_ptr;

    always_comb begin
        src_end     = {1'b0, src_addr_i} + {1'b0, len_bytes_i};
        dst_end     = {1'b0, dst_addr_i} + {1'b0, len_bytes_i};
        desc_valid  = (len_bytes_i != 32'd0) &&
                      (src_addr_i[1:0] == 2'b00) &&
                      (dst_addr_i[1:0] == 2'b00) &&
                      (len_bytes_i[1:0] == 2'b00) &&
                      (src_end <= MEM_BYTES) &&
                      (dst_end <= MEM_BYTES);
        next_rd_ptr = rd_ptr_q + {{(ADDR_BITS-1){1'b0}}, 1'b1};
        next_wr_ptr = wr_ptr_q + {{(ADDR_BITS-1){1'b0}}, 1'b1};
    end

    always_ff @(posedge clk_i) begin
        if (!rst_n_i) begin
            state_q       <= ST_IDLE;
            rd_ptr_q      <= '0;
            wr_ptr_q      <= '0;
            words_rem_q   <= '0;
            busy_o        <= 1'b0;
            done_o        <= 1'b0;
            error_o       <= 1'b0;
            done_pulse_o  <= 1'b0;
            error_pulse_o <= 1'b0;
            mem_rd_en_o   <= 1'b0;
            mem_rd_addr_o <= '0;
            mem_wr_en_o   <= 1'b0;
            mem_wr_addr_o <= '0;
            mem_wr_data_o <= '0;
        end else begin
            done_pulse_o  <= 1'b0;
            error_pulse_o <= 1'b0;
            mem_rd_en_o   <= 1'b0;
            mem_wr_en_o   <= 1'b0;

            if (clear_status_i && state_q == ST_IDLE) begin
                done_o  <= 1'b0;
                error_o <= 1'b0;
            end

            case (state_q)
                ST_IDLE: begin
                    busy_o <= 1'b0;
                    if (start_i) begin
                        if (!desc_valid) begin
                            done_o        <= 1'b0;
                            error_o       <= 1'b1;
                            error_pulse_o <= 1'b1;
                        end else begin
                            rd_ptr_q      <= src_addr_i[ADDR_BITS+1:2];
                            wr_ptr_q      <= dst_addr_i[ADDR_BITS+1:2];
                            words_rem_q   <= {2'b00, len_bytes_i[31:2]};
                            busy_o        <= 1'b1;
                            done_o        <= 1'b0;
                            error_o       <= 1'b0;
                            mem_rd_en_o   <= 1'b1;
                            mem_rd_addr_o <= src_addr_i[ADDR_BITS+1:2];
                            state_q       <= ST_WAIT_RD;
                        end
                    end
                end

                ST_READ: begin
                    mem_rd_en_o   <= 1'b1;
                    mem_rd_addr_o <= rd_ptr_q;
                    state_q       <= ST_WAIT_RD;
                end

                ST_WAIT_RD: begin
                    // BRAM latches mem_rd_data_i on this clock edge.
                    state_q <= ST_WRITE;
                end

                ST_WRITE: begin
                    mem_wr_en_o   <= 1'b1;
                    mem_wr_addr_o <= wr_ptr_q;
                    mem_wr_data_o <= mem_rd_data_i;
                    rd_ptr_q      <= next_rd_ptr;
                    wr_ptr_q      <= next_wr_ptr;
                    if (words_rem_q <= 32'd1) begin
                        words_rem_q <= '0;
                        state_q     <= ST_FINISH;
                    end else begin
                        words_rem_q <= words_rem_q - 32'd1;
                        state_q     <= ST_READ;
                    end
                end

                ST_FINISH: begin
                    // Final BRAM write commits on this edge before signalling done.
                    busy_o       <= 1'b0;
                    done_o       <= 1'b1;
                    done_pulse_o <= 1'b1;
                    state_q      <= ST_IDLE;
                end

                default: begin
                    state_q <= ST_IDLE;
                    busy_o  <= 1'b0;
                end
            endcase
        end
    end

endmodule
