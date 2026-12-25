## entrance
Welcome to the building of lecture 8, Discrete Cosine Transforms. Image transforms are important tools for compression, restoration and recognition. In this building, you learn that a transform decorrelates neighboring pixels, that an image can be written as a sum of basis images, and that block DCT coefficients gather at the top left. Walk to the right to see the slides in order.

## k1
Neighboring pixels take similar values. If you plot pairs of pixels as points, the points line up along the diagonal. In natural images, the correlation coefficient of neighboring pixels is about 0.95. After multiplying by the matrix H2, the points line up along the horizontal axis, and the correlation becomes almost 0. This is called decorrelation. Multiplying by H2 rotates the axes by 45 degrees and also includes a reflection of one axis. With decorrelation, the variance gathers in a few coefficients.

## k2
Basis vectors extended to two dimensions are basis images. A basis image is the tensor product, that is, the outer product, of a vertical and a horizontal basis vector. Any image can be written as a sum of basis images multiplied by coefficients. The 2×2 image in the example has the coefficients 6, minus 2, minus 4 and 0. The array of these coefficients is the expansion coefficients.

## k3
In JPEG, the image is split into 8×8 blocks, and each block gets a discrete cosine transform, a DCT. Large coefficients gather at the top left of each block, near DC. Even keeping only the largest 5 percent of the coefficients, the PSNR is 27.33 decibels. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: in an 8×8 block DCT, where in the block do the large coefficients gather? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="8×8 block DCT: where do the large coefficients gather?" choices="Bottom right, high|Center of block|Top left, near DC" answer=3

## wrong1
Not quite. The bottom right holds the high-frequency coefficients. In an image whose neighboring pixels are similar, high-frequency coefficients are small. Go back to the quiz room of the lecture 8 building and answer again.

## wrong2
Not quite. The coefficients are arranged from low to high frequency, and the center of the block holds middle frequencies. The large coefficients gather at the top left, near DC. Go back to the quiz room of the lecture 8 building and answer again.

## correct
Correct! The large block DCT coefficients gather at the top left of each block, near DC.
