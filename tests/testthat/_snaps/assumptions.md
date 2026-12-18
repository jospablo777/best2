# a fit lists its assumptions with a status each

    Code
      print(a[a$status == "confirm", ])
    Output
      CONFIRM Rows are independent: each unit appears once.
              Repeated measurements of one unit, or units counted in both arms,
              make the intervals too narrow. Fit one row per unit, such as a mean
              per user.
      CONFIRM Units were assigned to the arms at random, in the planned shares.
              Give the planned shares as best_fit(allocation = ) to test the arm
              sizes against them.
      CONFIRM Each arm is symmetric around its center.
              Fewer than 50 rows per arm: too few to judge the shape.
      CONFIRM The arms have tails of similar weight (they share nu).
              Fewer than 100 rows in an arm: too few to compare the tails.
      CONFIRM Units in one arm don't change the outcomes of the other arm.
              Shared resources, markets or social contact between arms bias the
              difference (interference).
      
      0 warnings, 5 to confirm.

