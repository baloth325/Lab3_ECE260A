// ECE260A Lab 3
// 4-tap unsigned FIR sum:  s = ar + br + cr + dr
// Same ports and same input/output registers as the other lab versions.
// Everything is in ONE module.
//
// Adder architecture (W&H Fig. 11.42 style):
//   CSA #1 : ar + br + cr          -> csa4_s (sum vector), csa4_c (carry vector)
//   CSA #2 : csa4_s + csa4_c + dr  -> csa5_s (sum vector), csa5_c (carry vector)
//   CLA    : csa5_s + csa5_c       -> sum   (the only carry-propagate adder)
//            two-level lookahead, 4-bit groups
 
module fir4csa_cla #(parameter w=16)(
  input                clk,
                       reset,
  input        [w-1:0] a,
  output logic [w+1:0] s);
 
// delay pipeline for input a
  logic [w-1:0] ar, br, cr, dr;
 
// CARRY SAVE ADDERS
  logic [w-1:0] csa4_s;     // CSA #1 sum vector     (w bits)
  logic [w  :0] csa4_c;     // CSA #1 carry vector   (w+1 bits, bit 0 = 0)
  logic [w  :0] csa5_s;     // CSA #2 sum vector     (w+1 bits)
  logic [w+1:0] csa5_c;     // CSA #2 carry vector   (w+2 bits, bit 0 = 0)
 
// CARRY LOOKAHEAD ADDER (final stage), n = w+2 bits
  localparam n  = w+2;
  localparam NB = (n+3)/4;  // number of 4-bit groups
  localparam NP = NB*4;     // width padded to a multiple of 4
 
  logic [n-1:0]  cla_x;     // csa5_s zero-extended to w+2 bits
  logic [NP-1:0] xp, yp, g, p, c, sp;   // c[i] = carry INTO bit i
  logic [NB-1:0] GG, PP;                // group generate / propagate
  logic [NB:0]   gc;                    // gc[k] = carry INTO group k
  logic          acc, prod;
  logic [w+1:0]  sum;
 
  always_comb begin
    // ---- CSA #1: ar + br + cr  (one full adder per bit, no carry chain)
    csa4_c[0] = 1'b0;
    for (int i = 0; i < w; i++)
      {csa4_c[i+1], csa4_s[i]} = ar[i] + br[i] + cr[i];
 
    // ---- CSA #2: csa4_s + csa4_c + dr
    csa5_c[0] = 1'b0;
    for (int i = 0; i < w; i++)
      {csa5_c[i+1], csa5_s[i]} = csa4_s[i] + csa4_c[i] + dr[i];
    csa5_s[w]   = csa4_c[w];    // top bit: only csa4_c[w] is nonzero, no FA needed
    csa5_c[w+1] = 1'b0;
 
    cla_x = {1'b0, csa5_s};
 
    // ---- final CLA: cla_x + csa5_c, carry-in = 0
    // zero-extend operands to padded width
    xp = '0;  yp = '0;
    xp[n-1:0] = cla_x;
    yp[n-1:0] = csa5_c;
 
    // bit-level generate / propagate
    g = xp & yp;
    p = xp ^ yp;
 
    // group generate / propagate (4-bit lookahead)
    for (int k = 0; k < NB; k++) begin
      GG[k] =  g[4*k+3]
             | (p[4*k+3] & g[4*k+2])
             | (p[4*k+3] & p[4*k+2] & g[4*k+1])
             | (p[4*k+3] & p[4*k+2] & p[4*k+1] & g[4*k]);
      PP[k] = &p[4*k +: 4];
    end
 
    // second-level lookahead: flat expansion of every group carry-in
    // gc[k+1] = GG[k] | PP[k]GG[k-1] | ... | PP[k]..PP[0]*cin  (cin = 0)
    gc[0] = 1'b0;
    for (int k = 0; k < NB; k++) begin
      acc  = 1'b0;
      prod = 1'b1;
      for (int m = k; m >= 0; m--) begin
        acc  = acc | (prod & GG[m]);
        prod = prod & PP[m];
      end
      gc[k+1] = acc;
    end
 
    // carries inside each group, straight from the group carry-in
    for (int k = 0; k < NB; k++) begin
      c[4*k]   = gc[k];
      c[4*k+1] = g[4*k]
               | (p[4*k] & gc[k]);
      c[4*k+2] = g[4*k+1]
               | (p[4*k+1] & g[4*k])
               | (p[4*k+1] & p[4*k] & gc[k]);
      c[4*k+3] = g[4*k+2]
               | (p[4*k+2] & g[4*k+1])
               | (p[4*k+2] & p[4*k+1] & g[4*k])
               | (p[4*k+2] & p[4*k+1] & p[4*k] & gc[k]);
    end
 
    // sum bits (final carry-out is always 0: total fits in w+2 bits)
    sp  = p ^ c;
    sum = sp[n-1:0];
  end
 
// sequential logic -- standardized for everyone
  always_ff @(posedge clk)
    if (reset) begin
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