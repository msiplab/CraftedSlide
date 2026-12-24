## entrance
Welcome to the building of lecture 11, Image Denoising. Noise is random, so it cannot be removed by subtracting it from the observation. In this building, you learn to think of denoising as MAP estimation, soft thresholding, which removes small coefficients, and ISTA, which solves the problem iteratively. Walk to the right to see the slides in order.

## k1
Noise added to the original image gives a grainy observation. Because the noise is random, it cannot be removed by subtraction. Instead, we use the estimate that maximizes the posterior probability, that is, MAP estimation. It becomes the problem of minimizing the sum of a fidelity term, for closeness to the observation, and a regularization term, for prior knowledge about the coefficients.

## k2
The coefficients of an image are sparse: they gather in a few large coefficients. The coefficients of noise, on the other hand, spread everywhere. With 1-norm regularization and an orthogonal dictionary, the answer is found coefficient by coefficient. Coefficients whose absolute value is at most lambda become 0, and larger ones move toward 0 by lambda. This is soft thresholding.

## k3
For a general dictionary, the proximal gradient method solves the problem iteratively. It takes one step along the gradient of the fidelity term, then applies the proximal operator of the regularization term. The proximal operator of the 1-norm is soft thresholding. This method is called ISTA. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: what kind of operation is the proximal operator of the 1-norm? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="What is the proximal operator of the 1-norm?" choices="Hard thresholding|Soft thresholding|Averaging filter" answer=2

## wrong1
Not quite. Hard thresholding sets small coefficients to 0 and keeps large ones as they are. The proximal operator of the 1-norm is soft thresholding, which also shrinks large coefficients by lambda. Go back to the quiz room of the lecture 11 building and answer again.

## wrong3
Not quite. An averaging filter is a linear filter that averages nearby values. The proximal operator of the 1-norm is soft thresholding, which shrinks the coefficients one by one. Go back to the quiz room of the lecture 11 building and answer again.

## correct
Correct! The proximal operator of the 1-norm is soft thresholding.
