## entrance
Welcome to the building of lecture 12, Image Restoration. We deal with the problem of estimating the original image from an observation with blur and noise. In this building, you learn the observation model, how regularization keeps noise from blowing up, and the measurement matrix for each problem. Walk to the right to see the slides in order.

## k1
The original image x, multiplied by the measurement matrix H, plus noise w, gives the observation v. As an equation, v equals H x plus w. Finding the original image x from the observation v is called an inverse problem. In this lecture, we look at many kinds of restoration with this single equation.

## k2
If deblurring is solved directly by least squares, the frequencies weakened by the blur are boosted strongly, and the noise blows up. So we add a regularization term to limit the gain. The Wiener filter is a typical example. In the example, the PSNR improved from minus 104 decibels with least squares to 23.6 decibels with the Wiener filter.

## k3
The form of the measurement matrix H depends on the problem. For denoising, it is the identity matrix; for deblurring, a convolution. For super-resolution, it is blur and downsampling. Inpainting uses missing pixels, and compressed sensing uses a random projection with downsampling. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: what does the measurement matrix H of super-resolution represent? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="What does the measurement matrix H of super-resolution represent?" choices="Missing pixels|Random projection|Blur, downsampling" answer=3

## wrong1
Not quite. Missing pixels are represented by the measurement matrix of inpainting. The measurement matrix of super-resolution is blur and downsampling, which observes a small, coarse image. Go back to the quiz room of the lecture 12 building and answer again.

## wrong2
Not quite. A random projection, combined with downsampling, is used for the observation in compressed sensing. In super-resolution, the observation is a coarse image, blurred and then downsampled. Go back to the quiz room of the lecture 12 building and answer again.

## correct
Correct! The measurement matrix of super-resolution represents blur and downsampling.
