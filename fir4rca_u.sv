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

// RIPPLE CARRY ADDER LOGIC

  logic         [w-1:0] csa1_s; //csa1 sum vector
  logic         [w:0]   csa1_c; //csa1 carry vector
  logic         [w:0]   csa2_s; //csa2 sum vector
  logic         [w+1:0] csa2_c; //csa2 carry vector

  localparam n = w+2;
  localparam NB = (n+3)/4;
  localparam NP = NB*4;

  logic         [n-1:0] cla_x;
  logic         [NP-1:0] xp, yp,g,p,c,sp;
  logic         [NB-1:0] GG, PP;
  logic         [NB:0]  gc;
  logic                 acc,prod;

  logic         [w+1:0] sum;

  always_comb begin
    csa1_c[0] = 1'b0;
    for(int i=0; i<w; i++)
      {csa1_c[i+1],csa1_s[i]} = ar[i]+br[i]+cr[i];
  end
  always_comb begin
    csa2_c[0] = 1'b0;
    for(int i=0; i<w; i++)
      {csa2_c[i+1],csa2_s[i]} = csa1_s[i]+csa1_c[i]+dr[i];
    csa2_s[w] = csa1_c[w];
    csa2_c[w+1] = 1'b0;





  cla_x = {1'b0, csa2_s};
  xp = '0; yp = '0;
  xp[n-1:0] = cla_x;
  yp[n-1:0] = csa2_c;

  g = xp & yp;
  p = xp ^ yp;



  for (int k=0; k<NB; k++) begin
	GG[k] = g[4*k+3] | (p[4*k+3]&g[4*k + 2]) | (p[4*k + 3] & p[4*k + 2] & g[4*k + 1]) | (p[4*k + 3] & p[4*k+2] & p[4*k + 1] & g[4*k]);
        PP[k] = &p[4*k +:4];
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
