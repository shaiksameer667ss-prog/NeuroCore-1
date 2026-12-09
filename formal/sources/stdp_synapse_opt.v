`timescale 1ns/1ps

module stdp_synapse_opt #(

    parameter signed [15:0] INITIAL_WEIGHT_Q = 16'sd2048,

    parameter signed [15:0] A_PLUS_Q = 16'sd205,
    parameter signed [15:0] A_MINUS_Q = 16'sd102,

    parameter signed [15:0] PRE_DECAY_Q = 16'sd3896,
    parameter signed [15:0] POST_DECAY_Q = 16'sd3896,

    parameter signed [15:0] MIN_WEIGHT_Q = 16'sd0,
    parameter signed [15:0] MAX_WEIGHT_Q = 16'sd4096

)(

    input wire clk,
    input wire rst_n,

    input wire pre_spike,
    input wire post_spike,

    output reg signed [15:0] weight_q,

    output reg signed [23:0] pre_trace_q,
    output reg signed [23:0] post_trace_q

);


    // ==============================================
    // 1. SATURATING TRACE ADDITION
    // ==============================================

    function signed [23:0] sat_add_trace;

        input signed [23:0] a;
        input signed [23:0] b;

        reg signed [24:0] sum;

        begin

            sum = {a[23], a} + {b[23], b};

            if (sum > 25'sd8388607)

                sat_add_trace = 24'sh7FFFFF;

            else if (sum < -25'sd8388608)

                sat_add_trace = 24'sh800000;

            else

                sat_add_trace = sum[23:0];

        end

    endfunction


    // ==============================================
    // 2. CONSTANT MULTIPLICATION FOR TRACE DECAY
    // ==============================================

    function signed [23:0] qmul_trace;

        input signed [23:0] trace;
        input signed [15:0] factor;

        reg signed [39:0] trace_ext;
        reg signed [39:0] factor_ext;

        reg signed [39:0] product;
        reg signed [39:0] rounded;

        begin

            trace_ext = {{16{trace[23]}}, trace};

            factor_ext = {{24{factor[15]}}, factor};

            // 3896 = 4096 - 128 - 64 - 8.
            // The branch is selected at synthesis time
            // when the decay parameter is constant.

            if (factor == 16'sd3896) begin

                product =
                    (trace_ext <<< 12)
                    - (trace_ext <<< 7)
                    - (trace_ext <<< 6)
                    - (trace_ext <<< 3);

            end

            else begin

                // General fallback for other parameters.
                product = trace_ext * factor_ext;

            end


            // Round symmetrically before dividing by 4096.
            if (product >= 0)

                rounded =
                    (product + 40'sd2048) >>> 12;

            else

                rounded =
                    -(((-product + 40'sd2048) >>> 12));


            if (rounded > 40'sd8388607)

                qmul_trace = 24'sh7FFFFF;

            else if (rounded < -40'sd8388608)

                qmul_trace = 24'sh800000;

            else

                qmul_trace = rounded[23:0];

        end

    endfunction


    // ==============================================
    // 3. CONSTANT MULTIPLICATION FOR LEARNING
    // ==============================================

    function signed [15:0] learning_mul;

        input signed [15:0] learning_rate;
        input signed [23:0] trace;

        reg signed [39:0] trace_ext;
        reg signed [39:0] rate_ext;

        reg signed [39:0] product;
        reg signed [39:0] rounded;

        begin

            trace_ext = {{16{trace[23]}}, trace};

            rate_ext = {{24{learning_rate[15]}}, learning_rate};


            // 205 = 128 + 64 + 8 + 4 + 1.
            if (learning_rate == 16'sd205) begin

                product =
                    (trace_ext <<< 7)
                    + (trace_ext <<< 6)
                    + (trace_ext <<< 3)
                    + (trace_ext <<< 2)
                    + trace_ext;

            end

            // 102 = 64 + 32 + 4 + 2.
            else if (learning_rate == 16'sd102) begin

                product =
                    (trace_ext <<< 6)
                    + (trace_ext <<< 5)
                    + (trace_ext <<< 2)
                    + (trace_ext <<< 1);

            end

            else begin

                // General fallback.
                product = rate_ext * trace_ext;

            end


            // Preserve the reference rounding behaviour.
            if (product >= 0)

                rounded =
                    (product + 40'sd2048) >>> 12;

            else

                rounded =
                    -(((-product + 40'sd2048) >>> 12));


            if (rounded > 40'sd32767)

                learning_mul = 16'sh7FFF;

            else if (rounded < -40'sd32768)

                learning_mul = 16'sh8000;

            else

                learning_mul = rounded[15:0];

        end

    endfunction


    // ==============================================
    // 4. WEIGHT LIMITS
    // ==============================================

    function signed [15:0] clip_weight;

        input signed [17:0] candidate;

        begin

            if (candidate < MIN_WEIGHT_Q)

                clip_weight = MIN_WEIGHT_Q;

            else if (candidate > MAX_WEIGHT_Q)

                clip_weight = MAX_WEIGHT_Q;

            else

                clip_weight = candidate[15:0];

        end

    endfunction


    // ==============================================
    // 5. TRACE DECAY
    // ==============================================

    wire signed [23:0] pre_trace_decayed_q;

    wire signed [23:0] post_trace_decayed_q;


    assign pre_trace_decayed_q =
        qmul_trace(pre_trace_q, PRE_DECAY_Q);

    assign post_trace_decayed_q =
        qmul_trace(post_trace_q, POST_DECAY_Q);


    // ==============================================
    // 6. LEARNING CALCULATION
    // ==============================================

    wire signed [15:0] potentiation_q;

    wire signed [15:0] depression_q;


    assign potentiation_q =
        learning_mul(A_PLUS_Q, pre_trace_decayed_q);

    assign depression_q =
        learning_mul(A_MINUS_Q, post_trace_decayed_q);


    // ==============================================
    // 7. TRACE UPDATE
    // ==============================================

    wire signed [23:0] next_pre_trace_q;

    wire signed [23:0] next_post_trace_q;


    assign next_pre_trace_q =
        sat_add_trace(
            pre_trace_decayed_q,
            pre_spike ? 24'sd4096 : 24'sd0
        );


    assign next_post_trace_q =
        sat_add_trace(
            post_trace_decayed_q,
            post_spike ? 24'sd4096 : 24'sd0
        );


    // ==============================================
    // 8. SYNAPTIC WEIGHT UPDATE
    // ==============================================

    reg signed [17:0] weight_candidate;


    always @* begin

        weight_candidate =
            {{2{weight_q[15]}}, weight_q};

        if (post_spike) begin

            weight_candidate =
                weight_candidate
                + {{2{potentiation_q[15]}}, potentiation_q};

        end

        if (pre_spike) begin

            weight_candidate =
                weight_candidate
                - {{2{depression_q[15]}}, depression_q};

        end

    end


    // ==============================================
    // 9. SEQUENTIAL STATE
    // ==============================================

    always @(posedge clk) begin

        if (!rst_n) begin

            weight_q <= INITIAL_WEIGHT_Q;

            pre_trace_q <= 24'sd0;

            post_trace_q <= 24'sd0;

        end

        else begin

            pre_trace_q <= next_pre_trace_q;

            post_trace_q <= next_post_trace_q;

            weight_q <= clip_weight(weight_candidate);

        end

    end

endmodule
