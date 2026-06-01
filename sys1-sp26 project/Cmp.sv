`include"core_struct.vh"
module Cmp (
    input CorePack::data_t a,
    input CorePack::data_t b,
    input CorePack::cmp_op_enum cmp_op,
    output cmp_res
);

    import CorePack::*;

    // fill your code
    always_comb begin
        cmp_res = 1'b0;

        case (cmp_op)
            CMP_NO: cmp_res = 1'b0; //不做跳转比较
            CMP_EQ: cmp_res = (a == b);
            CMP_NE: cmp_res = (a != b);
            CMP_LT: cmp_res = ($signed(a) < $signed(b));
            CMP_GE: cmp_res = ($signed(a) >= $signed(b));
            CMP_LTU: cmp_res = (a < b);
            CMP_GEU: cmp_res = (a >= b);
            CMP7: cmp_res = 1'b0; 
            default: cmp_res = 1'b0;
        endcase 
    end
endmodule