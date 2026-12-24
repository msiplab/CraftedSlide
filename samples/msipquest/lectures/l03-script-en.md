## entrance
Welcome to the building of lecture 3, Image Smoothing and Sharpening. In this building, you learn processing that decides each output pixel from the values in the neighborhood of the input pixel. We look at three things: smoothing with an averaging filter, sharpening with unsharp masking, and order-statistic filters, which decide the output by the ranks of the neighborhood values. Walk to the right to see the slides in order.

## k1
An averaging filter repeats the same computation at every pixel: the inner product of the neighborhood values and the weights called the filter kernel. A 3×3 averaging filter adds the nine values and divides by nine. In this example, the output is 15. It reduces noise and blurs the image smoothly.

## k2
The Laplacian, a second-order difference, extracts changes such as edges. Subtracting the Laplacian from the original image is unsharp masking. With four neighbors, the filter kernel has 5 at the center and minus 1 above, below, left and right. The edges are enhanced, and the image looks sharper.

## k3
An order-statistic filter sorts the neighborhood values in ascending order and outputs the K-th value. For 3×3, the 1st gives the minimum filter, the 5th the median filter, and the 9th the maximum filter. It does not keep sums, so it is a nonlinear filter. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: a 3×3 median filter sorts the neighborhood values in ascending order. Which value does it output? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="Which sorted value does a 3×3 median filter output?" choices="1st|5th|9th" answer=2

## wrong1
Not quite. Outputting the 1st value is the minimum filter, which makes dark areas grow. The middle of the nine values of 3×3 is the 5th. Go back to the quiz room of the lecture 3 building and answer again.

## wrong3
Not quite. Outputting the 9th value is the maximum filter, which makes bright areas grow. The middle of the nine values of 3×3 is the 5th. Go back to the quiz room of the lecture 3 building and answer again.

## correct
Correct! A 3×3 median filter outputs the 5th of the values sorted in ascending order.
