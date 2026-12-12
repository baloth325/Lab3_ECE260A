// ECE260A Lab 3
// keep the same input and output and the same input and output registers
// change the combinational addition part to something more optimal
// refer to Fig. 11.42(a) in W&H
module fir4rca_u #(parameter w=16)(
  input                      clk,
                             reset,
  input         [w-1:0] a,
  output logic  [w+1:0] s);
// delay pipeline for input a
  logic         [w-1:0] ar, br, cr, dr;

// 4:2 COMPRESSOR ROW
// Per column i:   ar + br + cr + dr + cin  =  sum + 2*(carry + cout)
//   cout  = maj(ar,br,cr)            -> next column's cin (does NOT depend on cin,
//                                       so there is no ripple across columns)
//   sum   = ar^br^cr^dr^cin          -> same column of the sum vector
//   carry = (ar^br^cr^dr) ? cin : dr -> next column of the carry vector
  logic         [w:0]   csa2_s;   // sum vector
  logic         [w+1:0] csa2_c;   // carry vector
  logic         [w-1:0] co42;     // horizontal carry-out of each column
  logic                 x12, x34, xx, cin42;

// CARRY LOOKAHEAD ADDER (final stage), n = w+2 bits
  localparam n  = w+2;
  localparam NB = (n+3)/4;
  localparam NP = NB*4;

  logic         [n-1:0] cla_x;
  logic         [NP-1:0] xp, yp,g,p,c,sp;
  logic         [NB-1:0] GG, PP;
  logic         [NB:0]  gc;
  logic                 acc,prod;

  logic         [w+1:0] sum;

  always_comb begin
    // ---- 4:2 compressor row
    csa2_c[0] = 1'b0;
    for (int i = 0; i < w; i++) begin
      x12   = ar[i] ^ br[i];
      x34   = cr[i] ^ dr[i];
      xx    = x12 ^ x34;
      cin42 = (i == 0) ? 1'b0 : co42[i-1];

      co42[i]       = x12 ? cr[i] : ar[i];     // = maj(ar,br,cr)
      csa2_s[i]     = xx ^ cin42;
      csa2_c[i+1]   = xx ? cin42 : dr[i];
    end
    csa2_s[w]   = co42[w-1];   // last horizontal carry lands in column w
    csa2_c[w+1] = 1'b0;

    // ---- final CLA: csa2_s + csa2_c, carry-in = 0
    cla_x = {1'b0, csa2_s};
    xp = '0; yp = '0;
    xp[n-1:0] = cla_x;
    yp[n-1:0] = csa2_c;

  g = xp & yp;
  p = xp ^ yp;

    for (int k = 0; k < NB; k++) begin
      GG[k] = g[4*k+3]
            | (p[4*k+3] & g[4*k+2])
            | (p[4*k+3] & p[4*k+2] & g[4*k+1])
            | (p[4*k+3] & p[4*k+2] & p[4*k+1] & g[4*k]);
      PP[k] = &p[4*k +: 4];
    end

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
