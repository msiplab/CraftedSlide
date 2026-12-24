## entrance
Welcome to the building of lecture 10, Redundant Transforms. A transform with more coefficients than pixels is called a redundant transform. In this building, you learn that a redundant dictionary has infinitely many coefficients, the solution with the least sum of squares, and the solution with the least sum of absolute values. Walk to the right to see the slides in order.

## k1
In a redundant dictionary, the number of atoms L is larger than the number of pixels N. As an example, let us represent one pixel with two atoms. There are any number of coefficients, on the green line, for which two-thirds times s0 plus one-third times s1 equals one-half. With infinitely many coefficients, the question is which one to choose.

## k2
The first choice is the solution with the least energy, that is, the least sum of squares of the coefficients. It is the point where a circle around the origin just touches the line, with coefficients 0.6 and 0.3. This solution is given by the pseudo-inverse. However, two nonzero coefficients remain.

## k3
The other is the solution with the least sum of absolute values of the coefficients. The point where a diamond touches the line lies on an axis, with coefficients 0.75 and 0. It is a sparse solution with only one nonzero coefficient. This method is called basis pursuit, and it can be solved by linear programming. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: which method minimizes the sum of absolute values of the coefficients? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="Which method minimizes the sum of absolute values of the coefficients?" choices="Basis pursuit|Pseudo-inverse|Matching pursuit" answer=1

## wrong2
Not quite. The pseudo-inverse gives the solution with the least sum of squares, the point the circle touches in the figure. Minimizing the sum of absolute values is basis pursuit, which finds the point the diamond touches. Go back to the quiz room of the lecture 10 building and answer again.

## wrong3
Not quite. Matching pursuit is a greedy method that picks, one at a time, the atom with the least error. It is used to reduce the number of nonzero coefficients. Minimizing the sum of absolute values is basis pursuit. Go back to the quiz room of the lecture 10 building and answer again.

## correct
Correct! The method that minimizes the sum of absolute values of the coefficients is basis pursuit.
