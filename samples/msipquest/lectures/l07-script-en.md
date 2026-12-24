## entrance
Welcome to the building of lecture 7, Geometric Image Processing. You learn resampling, which makes images smaller or larger. In this building, you learn the decimator, which applies an anti-aliasing filter before downsampling, the interpolator, which applies an interpolation filter after zero insertion, and bilinear interpolation, which interpolates an image vertically and then horizontally. Walk to the right to see the slides in order.

## k1
A decimator combines an anti-aliasing filter with downsampling. The ideal filter passes only 1 over M of the frequency band. Then, even if you keep only one of every M samples, the aliasing components do not overlap. In other words, the filter before downsampling suppresses aliasing.

## k2
An interpolator combines zero insertion with an interpolation filter. Inserting zeros makes extra copies of the spectrum appear, that is, imaging, and the interpolation filter suppresses them. For example, linear interpolation of 2, 0, 4, 0, 6 gives 2, 3, 4, 5, 6. To make up for the inserted zeros, the DC gain is set to M.

## k3
For images, one-dimensional interpolation is applied vertically and then horizontally. Linear interpolation in both directions is bilinear interpolation. With nearest-neighbor interpolation, diagonal edges become jagged, which is called jaggies. Bilinear interpolation keeps the original pixels and fills the pixels in between with averages of their neighbors, so it reduces jaggies. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: in decimation, what is the role of the filter applied before downsampling? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="In decimation, what does the filter before downsampling do?" choices="Suppress aliasing|Suppress imaging|Enhance edges" answer=1

## wrong2
Not quite. Suppressing imaging is the role of the interpolation filter applied after inserting zeros. In decimation, the filter before downsampling narrows the passband to suppress aliasing. Go back to the quiz room of the lecture 7 building and answer again.

## wrong3
Not quite. The filter before downsampling passes only low frequencies; it blurs. That is the opposite of edge enhancement, which boosts high frequencies. Go back to the quiz room of the lecture 7 building and answer again.

## correct
Correct! The filter before downsampling suppresses aliasing.
