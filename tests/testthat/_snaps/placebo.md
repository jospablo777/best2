# the print and the chart name what they show

    Code
      print(out)
    Output
      sales: the 12 values of month from 2012-01-01 on, minus the 12 before
      
        At that date: 11  95% HDI [7, 15]
        At 8 earlier dates: medians from -3 to 4
      
      v The 95% HDI leaves out zero in 0 of the 8 earlier dates.
        0 of the 8 earlier differences are as far from zero as the real one.
        Neighbouring dates share rows. Without sharing, 3 comparisons would fit in
        the time before 2012-01-01.
      
      # A tibble: 9 x 8
        date       placebo n_before n_after median lower upper leaves_out_zero
        <date>     <lgl>      <int>   <int>  <dbl> <dbl> <dbl> <lgl>          
      1 2010-01-01 TRUE          12      12     -3    -7     1 FALSE          
      2 2010-04-01 TRUE          12      12      1    -3     5 FALSE          
      3 2010-07-01 TRUE          12      12      2    -2     6 FALSE          
      4 2010-10-01 TRUE          12      12     -1    -5     3 FALSE          
      5 2011-01-01 TRUE          12      12      0    -4     4 FALSE          
      6 2011-04-01 TRUE          12      12      4     0     8 FALSE          
      7 2011-07-01 TRUE          12      12     -2    -6     2 FALSE          
      8 2011-10-01 TRUE          12      12      1    -3     5 FALSE          
      9 2012-01-01 FALSE         12      12     11     7    15 TRUE           

