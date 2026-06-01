`include "core_struct.vh"

module DataTrunc (
    input CorePack::data_t dmem_rdata,
    input CorePack::mem_op_enum mem_op,
    input CorePack::addr_t dmem_raddr,
    output CorePack::data_t read_data
);

  import CorePack::*;

  // Data trunction
  // fill your code
  logic [2:0] offset;
  assign offset = dmem_raddr[2:0];

  always_comb begin
    case (mem_op)
        // 无符号加载：零扩展
        MEM_UB: read_data = {56'b0, dmem_rdata[offset*8 +: 8]};
        MEM_UH: read_data = {48'b0, dmem_rdata[offset*8 +: 16]};
        MEM_UW: read_data = {32'b0, dmem_rdata[offset*8 +: 32]};
        
        // 有符号加载：符号扩展
        MEM_B:  read_data = {{56{dmem_rdata[offset*8+7]}}, dmem_rdata[offset*8 +: 8]};
        MEM_H:  read_data = {{48{dmem_rdata[offset*8+15]}}, dmem_rdata[offset*8 +: 16]};
        MEM_W:  read_data = {{32{dmem_rdata[offset*8+31]}}, dmem_rdata[offset*8 +: 32]};
        
        // 双字加载：直接传递
        MEM_D:  read_data = dmem_rdata;
        
        default: read_data = 64'b0;
    endcase
  end

endmodule