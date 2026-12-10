`timescale 1ns/1ps

module stdp_shared_engine #(

    parameter integer SYNAPSE_COUNT = 8,

    parameter signed [15:0] INITIAL_WEIGHT_Q = 16'sd2867,

    parameter signed [15:0] A_PLUS_Q = 16'sd205,

    parameter signed [15:0] A_MINUS_Q = 16'sd102,

    parameter signed [15:0] PRE_DECAY_Q = 16'sd3896,

    parameter signed [15:0] POST_DECAY_Q = 16'sd3896,

    parameter signed [15:0] MIN_WEIGHT_Q = 16'sd0,

    parameter signed [15:0] MAX_WEIGHT_Q = 16'sd4096

)(

    input wire clk,
    input wire rst_n,

    // One start pulse launches one logical update.
    input wire start,

    // Spike vectors are captured when start is accepted.
    input wire [SYNAPSE_COUNT-1:0] pre_spikes,
    input wire [SYNAPSE_COUNT-1:0] post_spikes,

    // Processing status.
    output reg busy,
    output reg done,

    // Individually stored synaptic state.
    output wire [SYNAPSE_COUNT*16-1:0] weights_flat,

    output wire [SYNAPSE_COUNT*24-1:0] pre_traces_flat,

    output wire [SYNAPSE_COUNT*24-1:0] post_traces_flat

);


    // ==============================================
    // 1. SYNAPSE STATE MEMORY
    // ==============================================

    localparam integer INDEX_WIDTH =
        (SYNAPSE_COUNT <= 2)
        ? 1
        : $clog2(SYNAPSE_COUNT);

    reg signed [15:0] weight_mem [0:SYNAPSE_COUNT-1];

    reg signed [23:0] pre_trace_mem [0:SYNAPSE_COUNT-1];

    reg signed [23:0] post_trace_mem [0:SYNAPSE_COUNT-1];


    // Captured events remain stable during processing.
    reg [SYNAPSE_COUNT-1:0] pre_latched;

    reg [SYNAPSE_COUNT-1:0] post_latched;

    // Index selects which synapse is currently being updated.
    reg [INDEX_WIDTH-1:0] index;

    integer reset_i;


    // ==============================================
    // 2. SATURATING TRACE ADDITION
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
    // 3. TRACE DECAY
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
            // Use shift-and-add for the standard decay.
            if (factor == 16'sd3896) begin

                product =
                    (trace_ext <<< 12)
                    - (trace_ext <<< 7)
                    - (trace_ext <<< 6)
                    - (trace_ext <<< 3);

            end

            else begin

                product = trace_ext * factor_ext;

            end

            // Match the original Q3.12 rounding.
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
    // 4. LEARNING RATE MULTIPLICATION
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

                product = rate_ext * trace_ext;

            end

            // Match the original rounding behaviour.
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
    // 5. WEIGHT CLIPPING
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
    // 6. SHARED ARITHMETIC INPUT SELECTION
    // ==============================================

    wire signed [23:0] selected_pre_trace;

    wire signed [23:0] selected_post_trace;

    wire signed [15:0] selected_weight;


    assign selected_pre_trace =
        pre_trace_mem[index];

    assign selected_post_trace =
        post_trace_mem[index];

    assign selected_weight =
        weight_mem[index];


    // One shared pair of decay units.
    wire signed [23:0] pre_decayed;

    wire signed [23:0] post_decayed;


    assign pre_decayed =
        qmul_trace(selected_pre_trace, PRE_DECAY_Q);

    assign post_decayed =
        qmul_trace(selected_post_trace, POST_DECAY_Q);


    // One shared pair of learning arithmetic units.
    wire signed [15:0] potentiation;

    wire signed [15:0] depression;


    assign potentiation =
        learning_mul(A_PLUS_Q, pre_decayed);

    assign depression =
        learning_mul(A_MINUS_Q, post_decayed);


    // One shared weight update datapath.
    reg signed [17:0] weight_candidate;


    always @* begin

        weight_candidate =
            {{2{selected_weight[15]}}, selected_weight};

        if (post_latched[index]) begin

            weight_candidate =
                weight_candidate
                + {{2{potentiation[15]}}, potentiation};

        end

        if (pre_latched[index]) begin

            weight_candidate =
                weight_candidate
                - {{2{depression[15]}}, depression};

        end

    end


    // Shared next-trace calculation.
    wire signed [23:0] next_pre_trace;

    wire signed [23:0] next_post_trace;


    assign next_pre_trace =
        sat_add_trace(
            pre_decayed,
            pre_latched[index] ? 24'sd4096 : 24'sd0
        );

    assign next_post_trace =
        sat_add_trace(
            post_decayed,
            post_latched[index] ? 24'sd4096 : 24'sd0
        );


    // ==============================================
    // 7. STATE OUTPUT PACKING
    // ==============================================

    genvar k;

    generate

        for (k = 0; k < SYNAPSE_COUNT; k = k + 1) begin : OUTPUT_PACK

            assign weights_flat[k*16 +: 16] =
                weight_mem[k];

            assign pre_traces_flat[k*24 +: 24] =
                pre_trace_mem[k];

            assign post_traces_flat[k*24 +: 24] =
                post_trace_mem[k];

        end

    endgenerate


    // ==============================================
    // 8. SHARED LEARNING SCHEDULER
    // ==============================================

    always @(posedge clk) begin

        if (!rst_n) begin

            busy <= 1'b0;

            done <= 1'b0;

            index <= 0;

            pre_latched <= 0;

            post_latched <= 0;

            // Initialize every synapse.
            for (
                reset_i = 0;
                reset_i < SYNAPSE_COUNT;
                reset_i = reset_i + 1
            ) begin

                weight_mem[reset_i] <= INITIAL_WEIGHT_Q;

                pre_trace_mem[reset_i] <= 24'sd0;

                post_trace_mem[reset_i] <= 24'sd0;

            end

        end

        else begin

            // Completion is a one-clock-cycle pulse.
            done <= 1'b0;


            // --------------------------------------
            // IDLE: ACCEPT A NEW LOGICAL UPDATE
            // --------------------------------------

            if (!busy) begin

                if (start) begin

                    pre_latched <= pre_spikes;

                    post_latched <= post_spikes;

                    index <= 0;

                    busy <= 1'b1;

                end

            end


            // --------------------------------------
            // BUSY: PROCESS ONE SYNAPSE PER CLOCK
            // --------------------------------------

            else begin

                weight_mem[index] <=
                    clip_weight(weight_candidate);

                pre_trace_mem[index] <=
                    next_pre_trace;

                post_trace_mem[index] <=
                    next_post_trace;


                // Last connection completes the update.
                if (index == SYNAPSE_COUNT - 1) begin

                    busy <= 1'b0;

                    done <= 1'b1;

                    index <= 0;

                end

                else begin

                    index <= index + 1'b1;

                end

            end

        end

    end


endmodule
