////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

package conv_pkg;

    localparam integer CONV_PKG_MAX_WIDTH = 1024;

    typedef logic [CONV_PKG_MAX_WIDTH-1:0] conv_vec_t;
    typedef logic signed [CONV_PKG_MAX_WIDTH-1:0] conv_svec_t;

    // -------------------------------------------------------------------------
    // Constant that tells whether we're simulating
    // -------------------------------------------------------------------------
    localparam bit simulating = 1'b1;

    // -------------------------------------------------------------------------
    // Constants for XBS
    // -------------------------------------------------------------------------
    // Arithmetic types
    localparam integer xlUnsigned = 1;
    localparam integer xlSigned   = 2;
    localparam integer xlFloat    = 3;

    // Constants for Quantization and Overflow
    localparam integer xlWrap        = 1;
    localparam integer xlSaturate    = 2;
    localparam integer xlTruncate    = 1;
    localparam integer xlRound       = 2;
    localparam integer xlRoundBanker = 3;

    // Constants for xladdsub s-function
    localparam integer xlAddMode = 1;
    localparam integer xlSubMode = 2;

    // display_precision is the number of digits to display in ModelTech's
    // waveform viewer ( used in to_string(inp : real) )
    localparam integer display_precision = 20;

    // -------------------------------------------------------------------------
    // Helper functions for the static-width SystemVerilog representation
    // -------------------------------------------------------------------------
    function automatic integer max(input integer L, input integer R);
        if (L > R) begin
            return L;
        end else begin
            return R;
        end
    endfunction

    function automatic integer min(input integer L, input integer R);
        if (L < R) begin
            return L;
        end else begin
            return R;
        end
    endfunction

    function automatic bit all_same_range(
        input conv_vec_t inp,
        input integer upper,
        input integer lower
    );
        bit result;
        result = 1'b1;
        if ((upper >= lower) && (upper < CONV_PKG_MAX_WIDTH) && (lower >= 0)) begin
            for (int i = lower + 1; i <= upper; i = i + 1) begin
                if (inp[i] !== inp[lower]) begin
                    result = 1'b0;
                end
            end
        end
        return result;
    endfunction

    function automatic bit all_zeros_range(
        input conv_vec_t inp,
        input integer upper,
        input integer lower
    );
        bit result;
        result = 1'b1;
        if ((upper >= lower) && (upper < CONV_PKG_MAX_WIDTH) && (lower >= 0)) begin
            for (int i = lower; i <= upper; i = i + 1) begin
                if (inp[i] !== 1'b0) begin
                    result = 1'b0;
                end
            end
        end
        return result;
    endfunction

    function automatic bit all_ones_range(
        input conv_vec_t inp,
        input integer upper,
        input integer lower
    );
        bit result;
        result = 1'b1;
        if ((upper >= lower) && (upper < CONV_PKG_MAX_WIDTH) && (lower >= 0)) begin
            for (int i = lower; i <= upper; i = i + 1) begin
                if (inp[i] !== 1'b1) begin
                    result = 1'b0;
                end
            end
        end
        return result;
    endfunction

    function automatic bit is_XorU_width(
        input conv_vec_t inp,
        input integer width
    );
        bit result;
        result = 1'b0;
        for (int i = 0; i < width && i < CONV_PKG_MAX_WIDTH; i = i + 1) begin
            if ((inp[i] === 1'bx) || (inp[i] === 1'bz)) begin
                result = 1'b1;
            end
        end
        return result;
    endfunction

    function automatic bit is_XorU(input conv_vec_t inp);
        return is_XorU_width(inp, CONV_PKG_MAX_WIDTH);
    endfunction

    function automatic conv_vec_t sign_ext_w(
        input conv_vec_t inp,
        input integer old_width,
        input integer new_width
    );
        conv_vec_t vec;
        conv_vec_t result;
        integer w;
        integer nw;
        vec = inp;
        result = '0;
        w = old_width;
        nw = new_width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        if (nw > CONV_PKG_MAX_WIDTH) begin
            nw = CONV_PKG_MAX_WIDTH;
        end
        if (nw >= w) begin
            for (int i = 0; i < w; i = i + 1) begin
                result[i] = vec[i];
            end
            if ((nw - 1) >= w && (w > 0)) begin
                for (int i = w; i < nw; i = i + 1) begin
                    result[i] = vec[w - 1];
                end
            end
        end else begin
            for (int i = 0; i < nw; i = i + 1) begin
                result[i] = vec[i];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t zero_ext_w(
        input conv_vec_t inp,
        input integer old_width,
        input integer new_width
    );
        conv_vec_t vec;
        conv_vec_t result;
        integer w;
        integer nw;
        integer copy_width;
        vec = inp;
        result = '0;
        w = old_width;
        nw = new_width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        if (nw > CONV_PKG_MAX_WIDTH) begin
            nw = CONV_PKG_MAX_WIDTH;
        end
        if (w < nw) begin
            copy_width = w;
        end else begin
            copy_width = nw;
        end
        for (int i = 0; i < copy_width; i = i + 1) begin
            result[i] = vec[i];
        end
        return result;
    endfunction

    function automatic conv_vec_t pad_LSB_w(
        input conv_vec_t inp,
        input integer orig_width,
        input integer new_width
    );
        conv_vec_t vec;
        conv_vec_t result;
        integer pos;
        integer owidth;
        integer nwidth;
        integer pad_pos;
        vec = inp;
        result = '0;
        owidth = orig_width;
        nwidth = new_width;
        if (owidth > CONV_PKG_MAX_WIDTH) begin
            owidth = CONV_PKG_MAX_WIDTH;
        end
        if (nwidth > CONV_PKG_MAX_WIDTH) begin
            nwidth = CONV_PKG_MAX_WIDTH;
        end
        pos = nwidth - 1;
        pad_pos = nwidth - owidth - 1;
        if (nwidth >= owidth) begin
            for (int i = owidth - 1; i >= 0; i = i - 1) begin
                if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                    result[pos] = vec[i];
                end
                pos = pos - 1;
            end
            if (pad_pos >= 0) begin
                for (int i = pad_pos; i >= 0; i = i - 1) begin
                    if (i < CONV_PKG_MAX_WIDTH) begin
                        result[i] = 1'b0;
                    end
                end
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t pad_LSB_arith_w(
        input conv_vec_t inp,
        input integer orig_width,
        input integer new_width,
        input integer arith
    );
        conv_vec_t vec;
        conv_vec_t result;
        integer pos;
        integer owidth;
        integer nwidth;
        vec = inp;
        result = '0;
        owidth = orig_width;
        nwidth = new_width;
        if (owidth > CONV_PKG_MAX_WIDTH) begin
            owidth = CONV_PKG_MAX_WIDTH;
        end
        if (nwidth > CONV_PKG_MAX_WIDTH) begin
            nwidth = CONV_PKG_MAX_WIDTH;
        end
        pos = nwidth - 1;
        if (arith == xlUnsigned) begin
            if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                result[pos] = 1'b0;
            end
            pos = pos - 1;
        end else begin
            if (owidth > 0 && pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                result[pos] = vec[owidth - 1];
            end
            pos = pos - 1;
        end
        if (nwidth >= owidth) begin
            for (int i = owidth - 1; i >= 0; i = i - 1) begin
                if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                    result[pos] = vec[i];
                end
                pos = pos - 1;
            end
            if (pos >= 0) begin
                for (int i = pos; i >= 0; i = i - 1) begin
                    if (i < CONV_PKG_MAX_WIDTH) begin
                        result[i] = 1'b0;
                    end
                end
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t extend_MSB_w(
        input conv_vec_t inp,
        input integer old_width,
        input integer new_width,
        input integer arith
    );
        conv_vec_t result;
        if (arith == xlUnsigned) begin
            result = zero_ext_w(inp, old_width, new_width);
        end else begin
            result = sign_ext_w(inp, old_width, new_width);
        end
        return result;
    endfunction

    function automatic conv_vec_t cast_w(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer left_of_dp;
        integer right_of_dp;
        integer j;
        integer owidth;
        integer nwidth;
        conv_vec_t vec;
        conv_vec_t result;
        owidth = old_width;
        nwidth = new_width;
        if (owidth > CONV_PKG_MAX_WIDTH) begin
            owidth = CONV_PKG_MAX_WIDTH;
        end
        if (nwidth > CONV_PKG_MAX_WIDTH) begin
            nwidth = CONV_PKG_MAX_WIDTH;
        end
        left_of_dp = (nwidth - new_bin_pt) - (owidth - old_bin_pt);
        right_of_dp = (new_bin_pt - old_bin_pt);
        vec = inp;
        result = '0;
        for (int i = nwidth - 1; i >= 0; i = i - 1) begin
            j = i - right_of_dp;
            if (j > owidth - 1) begin
                if (new_arith == xlUnsigned) begin
                    result[i] = 1'b0;
                end else begin
                    if (owidth > 0) begin
                        result[i] = vec[owidth - 1];
                    end else begin
                        result[i] = 1'b0;
                    end
                end
            end else if (j >= 0) begin
                if (j < CONV_PKG_MAX_WIDTH) begin
                    result[i] = vec[j];
                end
            end else begin
                result[i] = 1'b0;
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t max_signed(input integer width);
        conv_vec_t ones;
        conv_vec_t result;
        integer w;
        result = '0;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        ones = '0;
        if (w > 1) begin
            for (int i = 0; i < w - 1; i = i + 1) begin
                ones[i] = 1'b1;
            end
        end
        if (w > 0) begin
            result[w - 1] = 1'b0;
            for (int i = 0; i < w - 1; i = i + 1) begin
                result[i] = ones[i];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t min_signed(input integer width);
        conv_vec_t zeros;
        conv_vec_t result;
        integer w;
        result = '0;
        zeros = '0;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        if (w > 0) begin
            result[w - 1] = 1'b1;
            for (int i = 0; i < w - 1; i = i + 1) begin
                result[i] = zeros[i];
            end
        end
        return result;
    endfunction

    // -------------------------------------------------------------------------
    // Arithmetic conversion functions
    // -------------------------------------------------------------------------
    function automatic conv_vec_t std_logic_vector_to_unsigned(input conv_vec_t inp);
        return inp;
    endfunction

    function automatic conv_vec_t unsigned_to_std_logic_vector(input conv_vec_t inp);
        return inp;
    endfunction

    function automatic conv_svec_t std_logic_vector_to_signed(input conv_vec_t inp);
        return $signed(inp);
    endfunction

    function automatic conv_vec_t signed_to_std_logic_vector(input conv_svec_t inp);
        return inp;
    endfunction

    function automatic conv_svec_t unsigned_to_signed(input conv_vec_t inp);
        return $signed(inp);
    endfunction

    function automatic conv_vec_t signed_to_unsigned(input conv_svec_t inp);
        return inp;
    endfunction

    function automatic bit pos(input conv_vec_t inp, input integer arith);
        conv_vec_t vec;
        vec = inp;
        if (arith == xlUnsigned) begin
            return 1'b1;
        end else begin
            if (vec[CONV_PKG_MAX_WIDTH-1] === 1'b0) begin
                return 1'b1;
            end else begin
                return 1'b0;
            end
        end
    endfunction

    function automatic bit all_same(input conv_vec_t inp);
        return all_same_range(inp, CONV_PKG_MAX_WIDTH - 1, 0);
    endfunction

    function automatic bit all_zeros(input conv_vec_t inp);
        return all_zeros_range(inp, CONV_PKG_MAX_WIDTH - 1, 0);
    endfunction

    function automatic bit is_point_five_w(
        input conv_vec_t inp,
        input integer width
    );
        conv_vec_t vec;
        bit result;
        integer w;
        vec = inp;
        result = 1'b0;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        if (is_XorU_width(vec, w)) begin
            return 1'b0;
        end
        if (w > 1) begin
            if ((vec[w - 1] === 1'b1) && all_zeros_range(vec, w - 2, 0)) begin
                result = 1'b1;
            end else begin
                result = 1'b0;
            end
        end else begin
            if (w > 0) begin
                if (vec[w - 1] === 1'b1) begin
                    result = 1'b1;
                end else begin
                    result = 1'b0;
                end
            end
        end
        return result;
    endfunction

    function automatic bit is_point_five(input conv_vec_t inp);
        return is_point_five_w(inp, CONV_PKG_MAX_WIDTH);
    endfunction

    function automatic bit all_ones(input conv_vec_t inp);
        if (is_XorU_width(inp, CONV_PKG_MAX_WIDTH)) begin
            return 1'b0;
        end
        return all_ones_range(inp, CONV_PKG_MAX_WIDTH - 1, 0);
    endfunction

    // -------------------------------------------------------------------------
    // Type conversion functions
    // -------------------------------------------------------------------------
    function automatic integer full_precision_num_width(
        input integer quantization,
        input integer overflow,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer result;
        result = old_width + 2;
        return result;
    endfunction

    function automatic integer quantized_num_width(
        input integer quantization,
        input integer overflow,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer right_of_dp;
        integer left_of_dp;
        integer result;
        right_of_dp = max(new_bin_pt, old_bin_pt);
        left_of_dp = max((new_width - new_bin_pt), (old_width - old_bin_pt));
        result = (old_width + 2) + (new_bin_pt - old_bin_pt);
        return result;
    endfunction

    function automatic conv_vec_t convert_type(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith,
        input integer quantization,
        input integer overflow
    );
        integer fp_width;
        integer fp_bin_pt;
        integer fp_arith;
        conv_vec_t full_precision_result;
        integer q_width;
        integer q_bin_pt;
        integer q_arith;
        conv_vec_t quantized_result;
        conv_vec_t result;
        result = '0;
        fp_width = full_precision_num_width(
            quantization, overflow, old_width, old_bin_pt, old_arith,
            new_width, new_bin_pt, new_arith
        );
        fp_bin_pt = old_bin_pt;
        fp_arith = old_arith;
        full_precision_result = cast_w(
            inp, old_width, old_bin_pt, fp_width, fp_bin_pt, fp_arith
        );
        q_width = quantized_num_width(
            quantization, overflow, old_width, old_bin_pt, old_arith,
            new_width, new_bin_pt, new_arith
        );
        q_bin_pt = new_bin_pt;
        q_arith = old_arith;
        if (quantization == xlRound) begin
            quantized_result = round_towards_inf(
                full_precision_result, fp_width, fp_bin_pt, fp_arith,
                q_width, q_bin_pt, q_arith
            );
        end else if (quantization == xlRoundBanker) begin
            quantized_result = round_towards_even(
                full_precision_result, fp_width, fp_bin_pt, fp_arith,
                q_width, q_bin_pt, q_arith
            );
        end else begin
            quantized_result = trunc(
                full_precision_result, fp_width, fp_bin_pt, fp_arith,
                q_width, q_bin_pt, q_arith
            );
        end
        if (overflow == xlSaturate) begin
            result = saturation_arith(
                quantized_result, q_width, q_bin_pt, q_arith,
                new_width, new_bin_pt, new_arith
            );
        end else begin
            result = wrap_arith(
                quantized_result, q_width, q_bin_pt, q_arith,
                new_width, new_bin_pt, new_arith
            );
        end
        return result;
    endfunction

    function automatic conv_vec_t cast(
        input conv_vec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        return cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, new_arith
        );
    endfunction

    function automatic conv_vec_t shift_division_result_w(
        input conv_vec_t quotient,
        input conv_vec_t fraction,
        input integer q_width,
        input integer f_width,
        input integer fraction_width,
        input integer shift_value,
        input integer shift_dir
    );
        integer qw;
        integer fw;
        integer vec_MSB;
        integer result_MSB;
        integer result_LSB;
        integer result_width;
        logic [2*CONV_PKG_MAX_WIDTH-1:0] vec;
        conv_vec_t result;
        qw = q_width;
        fw = f_width;
        if (qw > CONV_PKG_MAX_WIDTH) begin
            qw = CONV_PKG_MAX_WIDTH;
        end
        if (fw > CONV_PKG_MAX_WIDTH) begin
            fw = CONV_PKG_MAX_WIDTH;
        end
        vec_MSB = qw + fw - 1;
        result_MSB = qw + fraction_width - 1;
        result_LSB = vec_MSB - result_MSB;
        result_width = result_MSB + 1;
        vec = '0;
        result = '0;
        for (int k = 0; k < qw; k = k + 1) begin
            if ((fw + k) < (2*CONV_PKG_MAX_WIDTH)) begin
                vec[fw + k] = quotient[k];
            end
        end
        for (int k = 0; k < fw; k = k + 1) begin
            if (k < (2*CONV_PKG_MAX_WIDTH)) begin
                vec[k] = fraction[k];
            end
        end
        if (shift_dir == 1) begin
            for (int i = vec_MSB; i >= 0; i = i - 1) begin
                if (i < shift_value) begin
                    vec[i] = 1'b0;
                end else begin
                    if ((i - shift_value) >= 0 && (i - shift_value) < (2*CONV_PKG_MAX_WIDTH)) begin
                        vec[i] = vec[i - shift_value];
                    end
                end
            end
        end else begin
            for (int i = 0; i <= vec_MSB; i = i + 1) begin
                if (i > vec_MSB - shift_value) begin
                    vec[i] = vec[vec_MSB];
                end else begin
                    if ((i + shift_value) < (2*CONV_PKG_MAX_WIDTH)) begin
                        vec[i] = vec[i + shift_value];
                    end
                end
            end
        end
        for (int k = 0; k < result_width && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
            if ((result_LSB + k) >= 0 && (result_LSB + k) < (2*CONV_PKG_MAX_WIDTH)) begin
                result[k] = vec[result_LSB + k];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t shift_division_result(
        input conv_vec_t quotient,
        input conv_vec_t fraction,
        input integer fraction_width,
        input integer shift_value,
        input integer shift_dir
    );
        return shift_division_result_w(
            quotient, fraction, CONV_PKG_MAX_WIDTH / 2, CONV_PKG_MAX_WIDTH / 2,
            fraction_width, shift_value, shift_dir
        );
    endfunction

    function automatic conv_vec_t shift_op_w(
        input conv_vec_t inp,
        input integer inp_width,
        input integer result_width,
        input integer shift_value,
        input integer shift_dir
    );
        integer iwidth;
        integer rwidth;
        integer vec_MSB;
        integer result_MSB;
        integer result_LSB;
        conv_vec_t vec;
        conv_vec_t result;
        iwidth = inp_width;
        rwidth = result_width;
        if (iwidth > CONV_PKG_MAX_WIDTH) begin
            iwidth = CONV_PKG_MAX_WIDTH;
        end
        if (rwidth > CONV_PKG_MAX_WIDTH) begin
            rwidth = CONV_PKG_MAX_WIDTH;
        end
        vec_MSB = iwidth - 1;
        result_MSB = rwidth - 1;
        result_LSB = vec_MSB - result_MSB;
        vec = inp;
        result = '0;
        if (shift_dir == 1) begin
            for (int i = vec_MSB; i >= 0; i = i - 1) begin
                if (i < shift_value) begin
                    vec[i] = 1'b0;
                end else begin
                    if ((i - shift_value) >= 0 && (i - shift_value) < CONV_PKG_MAX_WIDTH) begin
                        vec[i] = vec[i - shift_value];
                    end
                end
            end
        end else begin
            for (int i = 0; i <= vec_MSB; i = i + 1) begin
                if (i > vec_MSB - shift_value) begin
                    vec[i] = vec[vec_MSB];
                end else begin
                    if ((i + shift_value) < CONV_PKG_MAX_WIDTH) begin
                        vec[i] = vec[i + shift_value];
                    end
                end
            end
        end
        for (int k = 0; k <= result_MSB && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
            if ((result_LSB + k) >= 0 && (result_LSB + k) < CONV_PKG_MAX_WIDTH) begin
                result[k] = vec[result_LSB + k];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t shift_op(
        input conv_vec_t inp,
        input integer result_width,
        input integer shift_value,
        input integer shift_dir
    );
        return shift_op_w(
            inp, CONV_PKG_MAX_WIDTH, result_width, shift_value, shift_dir
        );
    endfunction

    function automatic conv_vec_t vec_slice(
        input conv_vec_t inp,
        input integer upper,
        input integer lower
    );
        conv_vec_t result;
        result = '0;
        if ((upper >= lower) && (lower >= 0) && (upper < CONV_PKG_MAX_WIDTH)) begin
            for (int k = 0; k <= (upper - lower); k = k + 1) begin
                result[k] = inp[lower + k];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t s2u_slice(
        input conv_svec_t inp,
        input integer upper,
        input integer lower
    );
        return vec_slice(inp, upper, lower);
    endfunction

    function automatic conv_vec_t u2u_slice(
        input conv_vec_t inp,
        input integer upper,
        input integer lower
    );
        return vec_slice(inp, upper, lower);
    endfunction

    function automatic conv_svec_t s2s_cast(
        input conv_svec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return $signed(cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlSigned
        ));
    endfunction

    function automatic conv_vec_t s2u_cast(
        input conv_svec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlSigned
        );
    endfunction

    function automatic conv_svec_t u2s_cast(
        input conv_vec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return $signed(cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlUnsigned
        ));
    endfunction

    function automatic conv_vec_t u2u_cast(
        input conv_vec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlUnsigned
        );
    endfunction

    function automatic conv_vec_t u2v_cast(
        input conv_vec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlUnsigned
        );
    endfunction

    function automatic conv_vec_t s2v_cast(
        input conv_svec_t inp,
        input integer old_bin_pt,
        input integer new_width,
        input integer new_bin_pt
    );
        return cast_w(
            inp, CONV_PKG_MAX_WIDTH, old_bin_pt, new_width, new_bin_pt, xlSigned
        );
    endfunction

    function automatic conv_svec_t boolean_to_signed(
        input bit inp,
        input integer width
    );
        conv_svec_t result;
        result = '0;
        if (inp) begin
            if (width > 0 && width <= CONV_PKG_MAX_WIDTH) begin
                result[0] = 1'b1;
            end
        end else begin
            if (width > 0 && width <= CONV_PKG_MAX_WIDTH) begin
                result[0] = 1'b0;
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t boolean_to_unsigned(
        input bit inp,
        input integer width
    );
        conv_vec_t result;
        result = '0;
        if (inp) begin
            if (width > 0 && width <= CONV_PKG_MAX_WIDTH) begin
                result[0] = 1'b1;
            end
        end else begin
            if (width > 0 && width <= CONV_PKG_MAX_WIDTH) begin
                result[0] = 1'b0;
            end
        end
        return result;
    endfunction

    function automatic logic [0:0] boolean_to_vector(input bit inp);
        logic [0:0] result;
        result = 1'b0;
        if (inp) begin
            result[0] = 1'b1;
        end else begin
            result[0] = 1'b0;
        end
        return result;
    endfunction

    function automatic logic [0:0] std_logic_to_vector(input logic inp);
        logic [0:0] result;
        result[0] = inp;
        return result;
    endfunction

    // -------------------------------------------------------------------------
    // Quantization functions
    // -------------------------------------------------------------------------
    function automatic conv_vec_t trunc(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer right_of_dp;
        integer slice_width;
        integer pad_width;
        integer abs_right;
        conv_vec_t vec;
        conv_vec_t slice_vec;
        conv_vec_t padded_vec;
        conv_vec_t result;
        vec = inp;
        result = '0;
        slice_vec = '0;
        padded_vec = '0;
        right_of_dp = (old_bin_pt - new_bin_pt);
        if (right_of_dp >= 0) begin
            slice_width = old_width - right_of_dp;
            if (slice_width < 0) begin
                slice_width = 0;
            end
            for (int k = 0; k < slice_width; k = k + 1) begin
                if ((right_of_dp + k) < CONV_PKG_MAX_WIDTH) begin
                    slice_vec[k] = vec[right_of_dp + k];
                end
            end
            if (new_arith == xlUnsigned) begin
                result = zero_ext_w(slice_vec, slice_width, new_width);
            end else begin
                result = sign_ext_w(slice_vec, slice_width, new_width);
            end
        end else begin
            if (right_of_dp < 0) begin
                abs_right = -right_of_dp;
            end else begin
                abs_right = right_of_dp;
            end
            pad_width = old_width + abs_right;
            padded_vec = pad_LSB_w(vec, old_width, pad_width);
            if (new_arith == xlUnsigned) begin
                result = zero_ext_w(padded_vec, pad_width, new_width);
            end else begin
                result = sign_ext_w(padded_vec, pad_width, new_width);
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t round_towards_inf(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer right_of_dp;
        integer expected_new_width;
        integer slice_width;
        integer pad_width;
        integer abs_right;
        conv_vec_t vec;
        conv_vec_t one_or_zero;
        conv_vec_t truncated_val;
        conv_vec_t slice_vec;
        conv_vec_t padded_vec;
        conv_vec_t result;
        vec = inp;
        result = '0;
        one_or_zero = '0;
        truncated_val = '0;
        slice_vec = '0;
        padded_vec = '0;
        right_of_dp = (old_bin_pt - new_bin_pt);
        expected_new_width = old_width - right_of_dp + 1;
        if (right_of_dp >= 0) begin
            slice_width = old_width - right_of_dp;
            if (slice_width < 0) begin
                slice_width = 0;
            end
            for (int k = 0; k < slice_width; k = k + 1) begin
                if ((right_of_dp + k) < CONV_PKG_MAX_WIDTH) begin
                    slice_vec[k] = vec[right_of_dp + k];
                end
            end
            if (new_arith == xlUnsigned) begin
                truncated_val = zero_ext_w(slice_vec, slice_width, new_width);
            end else begin
                truncated_val = sign_ext_w(slice_vec, slice_width, new_width);
            end
        end else begin
            if (right_of_dp < 0) begin
                abs_right = -right_of_dp;
            end else begin
                abs_right = right_of_dp;
            end
            pad_width = old_width + abs_right;
            padded_vec = pad_LSB_w(vec, old_width, pad_width);
            if (new_arith == xlUnsigned) begin
                truncated_val = zero_ext_w(padded_vec, pad_width, new_width);
            end else begin
                truncated_val = sign_ext_w(padded_vec, pad_width, new_width);
            end
        end
        one_or_zero = '0;
        if (new_arith == xlSigned) begin
            if (vec[old_width - 1] === 1'b0) begin
                one_or_zero[0] = 1'b1;
            end
            if ((right_of_dp >= 2) && (right_of_dp <= old_width)) begin
                if (all_zeros_range(vec, right_of_dp - 2, 0) == 1'b0) begin
                    one_or_zero[0] = 1'b1;
                end
            end
            if ((right_of_dp >= 1) && (right_of_dp <= old_width)) begin
                if (vec[right_of_dp - 1] === 1'b0) begin
                    one_or_zero[0] = 1'b0;
                end
            end else begin
                one_or_zero[0] = 1'b0;
            end
        end else begin
            if ((right_of_dp >= 1) && (right_of_dp <= old_width)) begin
                one_or_zero[0] = vec[right_of_dp - 1];
            end
        end
        if (new_arith == xlSigned) begin
            result = $unsigned($signed(truncated_val) + $signed(one_or_zero));
        end else begin
            result = truncated_val + one_or_zero;
        end
        for (int k = new_width; k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
            result[k] = 1'b0;
        end
        return result;
    endfunction

    function automatic conv_vec_t round_towards_even(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer right_of_dp;
        integer expected_new_width;
        integer slice_width;
        integer pad_width;
        integer abs_right;
        conv_vec_t vec;
        conv_vec_t one_or_zero;
        conv_vec_t truncated_val;
        conv_vec_t slice_vec;
        conv_vec_t padded_vec;
        conv_vec_t result;
        vec = inp;
        result = '0;
        one_or_zero = '0;
        truncated_val = '0;
        slice_vec = '0;
        padded_vec = '0;
        right_of_dp = (old_bin_pt - new_bin_pt);
        expected_new_width = old_width - right_of_dp + 1;
        if (right_of_dp >= 0) begin
            slice_width = old_width - right_of_dp;
            if (slice_width < 0) begin
                slice_width = 0;
            end
            for (int k = 0; k < slice_width; k = k + 1) begin
                if ((right_of_dp + k) < CONV_PKG_MAX_WIDTH) begin
                    slice_vec[k] = vec[right_of_dp + k];
                end
            end
            if (new_arith == xlUnsigned) begin
                truncated_val = zero_ext_w(slice_vec, slice_width, new_width);
            end else begin
                truncated_val = sign_ext_w(slice_vec, slice_width, new_width);
            end
        end else begin
            if (right_of_dp < 0) begin
                abs_right = -right_of_dp;
            end else begin
                abs_right = right_of_dp;
            end
            pad_width = old_width + abs_right;
            padded_vec = pad_LSB_w(vec, old_width, pad_width);
            if (new_arith == xlUnsigned) begin
                truncated_val = zero_ext_w(padded_vec, pad_width, new_width);
            end else begin
                truncated_val = sign_ext_w(padded_vec, pad_width, new_width);
            end
        end
        one_or_zero = '0;
        if ((right_of_dp >= 1) && (right_of_dp <= old_width)) begin
            if (is_point_five_w(vec, right_of_dp) == 1'b0) begin
                one_or_zero[0] = vec[right_of_dp - 1];
            end else begin
                if (right_of_dp < CONV_PKG_MAX_WIDTH) begin
                    one_or_zero[0] = vec[right_of_dp];
                end
            end
        end
        if (new_arith == xlSigned) begin
            result = $unsigned($signed(truncated_val) + $signed(one_or_zero));
        end else begin
            result = truncated_val + one_or_zero;
        end
        for (int k = new_width; k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
            result[k] = 1'b0;
        end
        return result;
    endfunction

    // -------------------------------------------------------------------------
    // Overflow functions
    // -------------------------------------------------------------------------
    function automatic conv_vec_t saturation_arith(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        integer left_of_dp;
        conv_vec_t vec;
        conv_vec_t result;
        bit overflow;
        vec = inp;
        overflow = 1'b1;
        result = '0;
        left_of_dp = (old_width - old_bin_pt) - (new_width - new_bin_pt);
        if (new_width >= old_width) begin
            overflow = 1'b0;
        end
        if (((old_arith == xlSigned) && (new_arith == xlSigned)) &&
            (old_width > new_width)) begin
            if (all_same_range(vec, old_width - 1, new_width - 1)) begin
                overflow = 1'b0;
            end
        end
        if ((old_arith == xlSigned) && (new_arith == xlUnsigned)) begin
            if (old_width > new_width) begin
                if (all_zeros_range(vec, old_width - 1, new_width)) begin
                    overflow = 1'b0;
                end
            end else begin
                if (old_width == new_width) begin
                    if (vec[new_width - 1] === 1'b0) begin
                        overflow = 1'b0;
                    end
                end
            end
        end
        if ((old_arith == xlUnsigned) && (new_arith == xlUnsigned)) begin
            if (old_width > new_width) begin
                if (all_zeros_range(vec, old_width - 1, new_width)) begin
                    overflow = 1'b0;
                end
            end else begin
                if (old_width == new_width) begin
                    overflow = 1'b0;
                end
            end
        end
        if (((old_arith == xlUnsigned) && (new_arith == xlSigned)) &&
            (old_width > new_width)) begin
            if (all_same_range(vec, old_width - 1, new_width - 1)) begin
                overflow = 1'b0;
            end
        end
        if (overflow) begin
            if (new_arith == xlSigned) begin
                if (vec[old_width - 1] === 1'b0) begin
                    result = max_signed(new_width);
                end else begin
                    result = min_signed(new_width);
                end
            end else begin
                if ((old_arith == xlSigned) && (vec[old_width - 1] === 1'b1)) begin
                    result = '0;
                end else begin
                    result = '0;
                    for (int k = 0; k < new_width && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
                        result[k] = 1'b1;
                    end
                end
            end
        end else begin
            if ((old_arith == xlSigned) && (new_arith == xlUnsigned)) begin
                if (vec[old_width - 1] === 1'b1) begin
                    vec = '0;
                end
            end
            if (new_width <= old_width) begin
                result = '0;
                for (int k = 0; k < new_width && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
                    if (k < CONV_PKG_MAX_WIDTH) begin
                        result[k] = vec[k];
                    end
                end
            end else begin
                if (new_arith == xlUnsigned) begin
                    result = zero_ext_w(vec, old_width, new_width);
                end else begin
                    result = sign_ext_w(vec, old_width, new_width);
                end
            end
        end
        for (int k = new_width; k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
            result[k] = 1'b0;
        end
        return result;
    endfunction

    function automatic conv_vec_t wrap_arith(
        input conv_vec_t inp,
        input integer old_width,
        input integer old_bin_pt,
        input integer old_arith,
        input integer new_width,
        input integer new_bin_pt,
        input integer new_arith
    );
        conv_vec_t result;
        integer result_arith;
        result_arith = -2147483648;
        if ((old_arith == xlSigned) && (new_arith == xlUnsigned)) begin
            result_arith = xlSigned;
        end
        result = cast_w(
            inp, old_width, old_bin_pt, new_width, new_bin_pt, result_arith
        );
        return result;
    endfunction

    // -------------------------------------------------------------------------
    // Binary point alignment functions
    // -------------------------------------------------------------------------
    function automatic integer fractional_bits(
        input integer a_bin_pt,
        input integer b_bin_pt
    );
        return max(a_bin_pt, b_bin_pt);
    endfunction

    function automatic integer integer_bits(
        input integer a_width,
        input integer a_bin_pt,
        input integer b_width,
        input integer b_bin_pt
    );
        return max(a_width - a_bin_pt, b_width - b_bin_pt);
    endfunction

    function automatic conv_vec_t sign_ext(
        input conv_vec_t inp,
        input integer new_width
    );
        return sign_ext_w(inp, CONV_PKG_MAX_WIDTH, new_width);
    endfunction

    function automatic conv_vec_t zero_ext(
        input conv_vec_t inp,
        input integer new_width
    );
        return zero_ext_w(inp, CONV_PKG_MAX_WIDTH, new_width);
    endfunction

    function automatic conv_vec_t extend_MSB(
        input conv_vec_t inp,
        input integer new_width,
        input integer arith
    );
        return extend_MSB_w(inp, CONV_PKG_MAX_WIDTH, new_width, arith);
    endfunction

    function automatic conv_vec_t align_input(
        input conv_vec_t inp,
        input integer old_width,
        input integer delta,
        input integer new_arith,
        input integer new_width
    );
        conv_vec_t vec;
        conv_vec_t padded_inp;
        conv_vec_t result;
        vec = inp;
        padded_inp = '0;
        result = '0;
        if (delta > 0) begin
            padded_inp = pad_LSB_w(vec, old_width, old_width + delta);
            result = extend_MSB_w(padded_inp, old_width + delta, new_width, new_arith);
        end else begin
            result = extend_MSB_w(vec, old_width, new_width, new_arith);
        end
        return result;
    endfunction

    function automatic conv_vec_t pad_LSB(
        input conv_vec_t inp,
        input integer new_width,
        input integer arith = -1
    );
        if (arith == -1) begin
            return pad_LSB_w(inp, CONV_PKG_MAX_WIDTH, new_width);
        end else begin
            return pad_LSB_arith_w(inp, CONV_PKG_MAX_WIDTH, new_width, arith);
        end
    endfunction

    function automatic bit str_eq(input string left, input string right);
        bit result;
        if (left.len() != right.len()) begin
            return 1'b0;
        end else begin
            result = 1'b1;
            for (int i = 0; i < left.len(); i = i + 1) begin
                if (left[i] !== right[i]) begin
                    return 1'b0;
                end
            end
            return 1'b1;
        end
    endfunction

    // -------------------------------------------------------------------------
    // Debugging and simulation functions
    // -------------------------------------------------------------------------
    function automatic bit is_binary_string_invalid(input string inp);
        bit result;
        result = 1'b0;
        for (int i = 0; i < inp.len(); i = i + 1) begin
            if (inp[i] === 8'h58) begin
                result = 1'b1;
            end
        end
        return result;
    endfunction

    function automatic bit is_binary_string_undefined(input string inp);
        bit result;
        result = 1'b0;
        for (int i = 0; i < inp.len(); i = i + 1) begin
            if (inp[i] === 8'h55) begin
                result = 1'b1;
            end
        end
        return result;
    endfunction

    function automatic real to_real(
        input conv_vec_t inp,
        input integer bin_pt,
        input integer arith
    );
        conv_vec_t vec;
        real result;
        real shift_val;
        real undefined_real;
        bit neg_num;
        vec = inp;
        result = 0.0;
        neg_num = 1'b0;
        if (vec[CONV_PKG_MAX_WIDTH-1] === 1'b1) begin
            neg_num = 1'b1;
        end
        for (int i = 0; i < CONV_PKG_MAX_WIDTH; i = i + 1) begin
            if ((vec[i] === 1'bx) || (vec[i] === 1'bz)) begin
                return undefined_real;
            end
            if (arith == xlSigned) begin
                if (neg_num) begin
                    if (vec[i] === 1'b0) begin
                        result = result + (2.0 ** i);
                    end
                end else begin
                    if (vec[i] === 1'b1) begin
                        result = result + (2.0 ** i);
                    end
                end
            end else begin
                if (vec[i] === 1'b1) begin
                    result = result + (2.0 ** i);
                end
            end
        end
        if (arith == xlSigned) begin
            if (neg_num) begin
                result = result + 1.0;
                result = result * (-1.0);
            end
        end
        shift_val = 2.0 ** (-1 * bin_pt);
        result = result * shift_val;
        return result;
    endfunction

    function automatic real std_logic_to_real(
        input logic inp,
        input integer bin_pt,
        input integer arith
    );
        real result;
        result = 0.0;
        if (inp === 1'b1) begin
            result = 1.0;
        end
        if (arith == xlSigned) begin
            $error("It doesn't make sense to convert a 1 bit number to a signed real.");
        end
        return result;
    endfunction

    function automatic conv_vec_t real_to_std_logic_vector(
        input real inp,
        input integer width,
        input integer bin_pt,
        input integer arith
    );
        real real_val;
        integer int_val;
        integer w;
        conv_vec_t result;
        conv_svec_t signed_val;
        conv_vec_t unsigned_val;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        real_val = inp;
        int_val = $rtoi(real_val * (2.0 ** bin_pt));
        signed_val = $signed(int_val);
        unsigned_val = $unsigned(int_val);
        result = '0;
        if (arith == xlSigned) begin
            for (int k = 0; k < w; k = k + 1) begin
                result[k] = signed_val[k];
            end
        end else begin
            for (int k = 0; k < w; k = k + 1) begin
                result[k] = unsigned_val[k];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t real_string_to_std_logic_vector(
        input string inp,
        input integer width,
        input integer bin_pt,
        input integer arith
    );
        conv_vec_t result;
        result = '0;
        return result;
    endfunction

    function automatic bit valid_bin_string(input string inp);
        if (inp.len() >= 2) begin
            if ((inp[0] === 8'h30) && (inp[1] === 8'h62)) begin
                return 1'b1;
            end else begin
                return 1'b0;
            end
        end else begin
            return 1'b0;
        end
    endfunction

    function automatic string makeZeroBinStr(input integer width);
        string result;
        result = "";
        result = $sformatf("%s%s", result, "0");
        result = $sformatf("%s%s", result, "b");
        for (int i = 0; i < width; i = i + 1) begin
            result = $sformatf("%s%s", result, "0");
        end
        result = $sformatf("%s%s", result, ".");
        return result;
    endfunction

    function automatic conv_vec_t integer_to_std_logic_vector(
        input integer inp,
        input integer width,
        input integer arith
    );
        conv_svec_t signed_val;
        conv_vec_t unsigned_val;
        conv_vec_t result;
        integer w;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        signed_val = $signed(inp);
        unsigned_val = $unsigned(inp);
        result = '0;
        if (arith == xlSigned) begin
            for (int k = 0; k < w; k = k + 1) begin
                result[k] = signed_val[k];
            end
        end else begin
            for (int k = 0; k < w; k = k + 1) begin
                result[k] = unsigned_val[k];
            end
        end
        return result;
    endfunction

    function automatic integer std_logic_vector_to_integer(
        input conv_vec_t inp,
        input integer arith
    );
        integer result;
        if (arith == xlSigned) begin
            result = $signed(inp);
        end else begin
            result = $unsigned(inp);
        end
        return result;
    endfunction

    function automatic integer std_logic_to_integer(input logic inp = 1'b0);
        if (inp === 1'b1) begin
            return 1;
        end else begin
            return 0;
        end
    endfunction

    function automatic conv_vec_t bin_string_to_std_logic_vector(input string inp);
        integer pos;
        conv_vec_t result;
        byte ch;
        result = '0;
        pos = inp.len() - 1;
        result = '0;
        for (int i = 0; i < inp.len(); i = i + 1) begin
            ch = inp[i];
            if ((pos < 0) && ((ch === 8'h30) || (ch === 8'h31) ||
                              (ch === 8'h58) || (ch === 8'h55))) begin
                $error("Input string is larger than output std_logic_vector. Truncating output.");
                return result;
            end
            if (ch === 8'h30) begin
                if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                    result[pos] = 1'b0;
                end
                pos = pos - 1;
            end
            if (ch === 8'h31) begin
                if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                    result[pos] = 1'b1;
                end
                pos = pos - 1;
            end
            if ((ch === 8'h58) || (ch === 8'h55)) begin
                if (pos >= 0 && pos < CONV_PKG_MAX_WIDTH) begin
                    result[pos] = 1'bx;
                end
                pos = pos - 1;
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t bin_string_element_to_std_logic_vector(
        input string inp,
        input integer width,
        input integer index
    );
        integer str_width;
        integer inp_len;
        integer num_elements;
        integer reverse_index;
        integer left_pos;
        integer right_pos;
        conv_vec_t result;
        conv_vec_t tmp;
        inp_len = inp.len();
        str_width = width + 4;
        num_elements = (inp_len + 1) / str_width;
        reverse_index = (num_elements - 1) - index;
        left_pos = 0;
        right_pos = 0;
        result = '0;
        if ((reverse_index == 0) && (reverse_index < num_elements) &&
            (inp_len - 3 >= width)) begin
            left_pos = 1;
            right_pos = width + 3;
            tmp = bin_string_to_std_logic_vector(inp.substr(left_pos - 1, right_pos - 1));
            result = '0;
            for (int k = 0; k < width && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
                result[k] = tmp[k];
            end
        end
        if ((reverse_index > 0) && (reverse_index < num_elements) &&
            (inp_len - 3 >= width)) begin
            left_pos = (reverse_index * str_width) + 1;
            right_pos = left_pos + width + 2;
            tmp = bin_string_to_std_logic_vector(inp.substr(left_pos - 1, right_pos - 1));
            result = '0;
            for (int k = 0; k < width && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
                result[k] = tmp[k];
            end
        end
        return result;
    endfunction

    function automatic conv_vec_t hex_string_to_std_logic_vector(
        input string inp,
        input integer width
    );
        integer strlen;
        conv_vec_t result;
        logic [CONV_PKG_MAX_WIDTH-1:0] bitval;
        integer posn;
        byte ch;
        integer w;
        strlen = inp.len();
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        result = '0;
        bitval = '0;
        posn = (strlen * 4) - 1;
        for (int i = 0; i < strlen; i = i + 1) begin
            ch = inp[i];
            case (ch)
                8'h30: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0000;
                end
                8'h31: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0001;
                end
                8'h32: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0010;
                end
                8'h33: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0011;
                end
                8'h34: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0100;
                end
                8'h35: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0101;
                end
                8'h36: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0110;
                end
                8'h37: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b0111;
                end
                8'h38: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1000;
                end
                8'h39: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1001;
                end
                8'h41, 8'h61: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1010;
                end
                8'h42, 8'h62: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1011;
                end
                8'h43, 8'h63: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1100;
                end
                8'h44, 8'h64: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1101;
                end
                8'h45, 8'h65: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1110;
                end
                8'h46, 8'h66: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) bitval[posn -: 4] = 4'b1111;
                end
                default: begin
                    if (posn >= 3 && posn < CONV_PKG_MAX_WIDTH) begin
                        bitval[posn -: 4] = 4'bxxxx;
                    end
                    $error("Invalid hex value");
                end
            endcase
            posn = posn - 4;
        end
        if (w <= strlen * 4) begin
            for (int k = 0; k < w; k = k + 1) begin
                result[k] = bitval[k];
            end
        end else begin
            for (int k = 0; k < strlen * 4 && k < CONV_PKG_MAX_WIDTH; k = k + 1) begin
                result[k] = bitval[k];
            end
        end
        return result;
    endfunction

    function automatic string to_char(input logic inp);
        case (inp)
            1'b0: return "0";
            1'b1: return "1";
            1'bz: return "Z";
            default: return "X";
        endcase
    endfunction

    function automatic string vector_to_bin_string_w(
        input conv_vec_t inp,
        input integer width
    );
        conv_vec_t vec;
        string result;
        integer w;
        vec = inp;
        result = "";
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        for (int i = 0; i < w; i = i + 1) begin
            result = $sformatf("%s%s", result, to_char(vec[w - 1 - i]));
        end
        return result;
    endfunction

    function automatic string std_logic_vector_to_bin_string(input conv_vec_t inp);
        return vector_to_bin_string_w(inp, CONV_PKG_MAX_WIDTH);
    endfunction

    function automatic string std_logic_to_bin_string(input logic inp);
        string result;
        result = "0b";
        result = $sformatf("%s%s", result, to_char(inp));
        return result;
    endfunction

    function automatic string vector_to_bin_string_w_point_w(
        input conv_vec_t inp,
        input integer width,
        input integer bin_pt
    );
        conv_vec_t vec;
        string result;
        integer str_pos;
        integer w;
        vec = inp;
        w = width;
        if (w > CONV_PKG_MAX_WIDTH) begin
            w = CONV_PKG_MAX_WIDTH;
        end
        result = "";
        str_pos = 1;
        result = $sformatf("%s%s", result, "0");
        str_pos = 2;
        result = $sformatf("%s%s", result, "b");
        str_pos = 3;
        for (int i = w - 1; i >= 0; i = i - 1) begin
            if (((w + 3) - bin_pt) == str_pos) begin
                result = $sformatf("%s%s", result, ".");
                str_pos = str_pos + 1;
            end
            result = $sformatf("%s%s", result, to_char(vec[i]));
            str_pos = str_pos + 1;
        end
        if (bin_pt == 0) begin
            result = $sformatf("%s%s", result, ".");
        end
        return result;
    endfunction

    function automatic string std_logic_vector_to_bin_string_w_point(
        input conv_vec_t inp,
        input integer bin_pt
    );
        return vector_to_bin_string_w_point_w(inp, CONV_PKG_MAX_WIDTH, bin_pt);
    endfunction

    function automatic string real_to_bin_string(
        input real inp,
        input integer width,
        input integer bin_pt,
        input integer arith
    );
        string result;
        conv_vec_t vec;
        vec = real_to_std_logic_vector(inp, width, bin_pt, arith);
        result = vector_to_bin_string_w(vec, width);
        return result;
    endfunction

    function automatic string real_to_string(input real inp);
        string result;
        string img;
        img = $sformatf("%g", inp);
        result = "";
        for (int i = 0; i < display_precision; i = i + 1) begin
            if (i < img.len()) begin
                result = $sformatf("%s%c", result, img[i]);
            end else begin
                result = $sformatf("%s ", result);
            end
        end
        return result;
    endfunction

endpackage : conv_pkg
