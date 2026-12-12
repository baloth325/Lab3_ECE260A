// ECE260A Lab 3
// Same ports and same input/output registers as fir4rca_cas_u.
// The combinational adder is replaced with carry lookahead adders (CLA):
// each ripple carry adder in the cascade is swapped for a two-level CLA.
//
// cla_adder: 4-bit groups.
//   Level 1 (inside a group): carries computed directly from g/p (no ripple)
//   Level 2 (across groups) : group generate/propagate (GG/PP) are expanded
//                             so every group carry-in is a flat AND-OR of
//                             GG/PP terms and cin (no ripple between groups)
// Works for any width n (padded internally to a multiple of 4).

module cla_adder #(parameter n=16)(
  input  logic [n-1:0] x, y,
  input  logic         cin,
  output logic [n-1:0] sum,
  output logic         cout);

  localparam NB = (n+3)/4;     // number of 4-bit groups
  localparam NP = NB*4;        // padded width

  logic [NP-1:0] xp, yp, g, p, c, sp;   // c[i] = carry INTO bit i
  logic [NB-1:0] GG, PP;                // group generate / propagate
  logic [NB:0]   gc;                    // gc[k] = carry INTO group k
  logic [NP:0]   cfull;
  logic          acc, prod;

  always_comb begin
    // zero-extend operands to padded width
    xp = '0;  yp = '0;
    xp[n-1:0] = x;
    yp[n-1:0] = y;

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

    // second-level lookahead: flat expansion of every group carry
    // gc[k+1] = GG[k] | PP[k]GG[k-1] | ... | PP[k]..PP[0]cin
    gc[0] = cin;
    for (int k = 0; k < NB; k++) begin
      acc  = 1'b0;
      prod = 1'b1;
      for (int m = k; m >= 0; m--) begin
        acc  = acc | (prod & GG[m]);
        prod = prod & PP[m];
      end
      acc   = acc | (prod & cin);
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

    // sum bits and carry out (padded bits are 0, so carry into bit n
    // equals the carry out of the real n bits)
    sp          = p ^ c;
    sum         = sp[n-1:0];
    cfull       = {gc[NB], c};
    cout        = cfull[n];
  end
endmodule


module fir4rca_cla #(parameter w=16)(
  input                      clk,
                             reset,
  input         [w-1:0] a,
  output logic  [w+1:0] s);

// delay pipeline for input a
  logic         [w-1:0] ar, br, cr, dr;

// CARRY LOOKAHEAD ADDER LOGIC

  logic [w-1:0] cla1_s;
  logic         cla1_co;
  logic [w:0]   cla2_s;
  logic         cla2_co;
  logic [w+1:0] cla3_s;
  logic         cla3_co;

  logic [w:0]   rc1;      // ar + br        (w+1 bits)
  logic [w+1:0] rc2;      // ar + br + cr   (w+2 bits)
  logic [w:0]   cr2;
  logic [w+1:0] dr3;
  logic [w+1:0] sum;

  cla_adder #(.n(w))   u_cla1 (.x(ar),  .y(br),  .cin(1'b0), .sum(cla1_s), .cout(cla1_co));
  assign rc1 = {cla1_co, cla1_s};

  assign cr2 = {1'b0, cr};
  cla_adder #(.n(w+1)) u_cla2 (.x(rc1), .y(cr2), .cin(1'b0), .sum(cla2_s), .cout(cla2_co));
  assign rc2 = {cla2_co, cla2_s};

  assign dr3 = {2'b0, dr};
  cla_adder #(.n(w+2)) u_cla3 (.x(rc2), .y(dr3), .cin(1'b0), .sum(cla3_s), .cout(cla3_co));

  always_comb
    sum = cla3_s;

// END OF CARRY LOOKAHEAD ADDER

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
