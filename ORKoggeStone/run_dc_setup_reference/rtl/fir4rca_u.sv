// ECE260A Lab 3
// 4-tap unsigned FIR sum: s = ar + br + cr + dr
// Same ports/registers as the other lab versions; module name kept as
// fir4rca_u so existing simulation and run_dc.tcl work unchanged.
// (Keep ONLY ONE file defining fir4rca_u in ./rtl.)
//
// Adder architecture:
//   compressor row (two 3:2 CSA levels, written as the 4:2 equations)
//   -> final Kogge-Stone parallel-prefix adder (log2(18) -> 5 levels of
//      2-input AO cells, no wide AND-OR gates)
module fir4rca_u #(parameter w=16)(
  input                      clk,
                             reset,
  input         [w-1:0] a,
  output logic  [w+1:0] s);
// delay pipeline for input a
  logic         [w-1:0] ar, br, cr, dr;

// COMPRESSOR ROW
  logic         [w:0]   csa2_s;   // sum vector
  logic         [w+1:0] csa2_c;   // carry vector
  logic         [w-1:0] co42;     // horizontal carry-out of each column
  logic                 x12, x34, xx, cin42;

// KOGGE-STONE FINAL ADDER, n = w+2 bits
  localparam n  = w+2;
  localparam LV = $clog2(n);       // number of prefix levels (5 for n=18)

  logic [n-1:0] ax, bx;            // adder operands
  logic [n-1:0] p0;                // bit propagate (kept for the sum XOR)
  logic [n-1:0] G [0:LV];          // group generate per level
  logic [n-1:0] P [0:LV];          // group propagate per level
  logic [n-1:0] carry;             // carry INTO each bit
  logic [w+1:0] sum;

  always_comb begin
    // ---- compressor row
    csa2_c[0] = 1'b0;
    for (int i = 0; i < w; i++) begin
      x12   = ar[i] ^ br[i];
      x34   = cr[i] ^ dr[i];
      xx    = x12 ^ x34;
      cin42 = (i == 0) ? 1'b0 : co42[i-1];

      co42[i]       = x12 ? cr[i] : ar[i];     // maj(ar,br,cr)
      csa2_s[i]     = xx ^ cin42;
      csa2_c[i+1]   = xx ? cin42 : dr[i];
    end
    csa2_s[w]   = co42[w-1];
    csa2_c[w+1] = 1'b0;

    // ---- Kogge-Stone prefix adder: ax + bx, carry-in = 0
    ax = {1'b0, csa2_s};
    bx = csa2_c;
    p0   = ax ^ bx;
    G[0] = ax & bx;
    P[0] = ax|bx;

    for (int l = 0; l < LV; l++) begin
      for (int i = 0; i < n; i++) begin
        if (i >= (1 << l)) begin
          G[l+1][i] = G[l][i] | (P[l][i] & G[l][i - (1 << l)]);
          P[l+1][i] = P[l][i] &  P[l][i - (1 << l)];
        end
        else begin
          G[l+1][i] = G[l][i];
          P[l+1][i] = P[l][i];
        end
      end
    end

    // carry into bit i is the group generate of bits [i-1:0]
    carry[0] = 1'b0;
    for (int i = 1; i < n; i++)
      carry[i] = G[LV][i-1];

    sum = p0 ^ carry;      // final carry-out is always 0: total fits in w+2 bits
  end

// sequential logic -- standardized for everyone
  always_ff @(posedge clk)
    if(reset) begin
      ar <= 'b0;
      br <= 'b0;
      cr <= 'b0;
      dr <= 'b0;
      s  <= 'b0;
    end
    else begin
      ar <= a;
      br <= ar;
      cr <= br;
      dr <= cr;
      s  <= sum;
    end

endmodule
