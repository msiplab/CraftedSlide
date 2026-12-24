## entrance
Welcome to the building of lecture 4, Linear Shift-Invariant Systems. Filters like the average and the Laplacian in the previous lecture can all be treated together as linear shift-invariant systems. In this building, you learn linearity and shift invariance, the impulse response and convolution, and how to represent a system as a matrix. Walk to the right to see the slides in order.

## k1
A system is a mapping that takes an array and returns an array. Linearity means that if you put in a weighted sum of inputs, the output is the same weighted sum of the outputs. Shift invariance means that if you shift the input, the output shifts by the same amount. A system with both is a linear shift-invariant system.

## k2
The output for a unit impulse, which is 1 only at the origin, is called the impulse response. The output of a linear shift-invariant system is the convolution of the input and the impulse response. For example, convolving 1, 2, 3 with an impulse response of three one-thirds gives one-third, 1, 2, five-thirds, and 1. The system is characterized by its impulse response.

## k3
A linear system, even one that is not shift-invariant, can always be written as a matrix. This is the matrix representation. Stack the image column by column, from top to bottom, into a column vector. Then the output is a matrix times a vector. Each column of the matrix is the response to an image with a single 1, that is, a standard basis array. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: what single thing determines how a linear shift-invariant system works? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="What alone determines a linear shift-invariant system?" choices="Impulse response|Histogram|Neighborhood median" answer=1

## wrong2
Not quite. A histogram shows the distribution of pixel values; it does not determine how a system works. What determines a linear shift-invariant system is its output for an impulse, that is, the impulse response. Go back to the quiz room of the lecture 4 building and answer again.

## wrong3
Not quite. The neighborhood median is not linear. The medians of 9, 0, 0 and of 0, 0, 9 are both 0, but the median of their sum, 9, 0, 9, is 9. A linear shift-invariant system is a convolution with the impulse response. Go back to the quiz room of the lecture 4 building and answer again.

## correct
Correct! A linear shift-invariant system is characterized by its impulse response, and its output is the convolution with the impulse response.
