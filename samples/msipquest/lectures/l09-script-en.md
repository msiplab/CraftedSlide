## entrance
Welcome to the building of lecture 9, Discrete Wavelet Transforms. A filter bank, which combines filters and downsampling, can split a signal and put it back together. In this building, you learn how splitting into average and difference can be undone, the artifacts of block transforms, and the discrete wavelet transform, the DWT, with multiresolution. Walk to the right to see the slides in order.

## k1
An analysis filter bank splits the input into an average and a difference, and downsamples each by 2. The average is a coarse approximation, and the difference is the fine detail. For example, for the pair 3 and 1, the average is 2 and half the difference is 1. In the synthesis filter bank, 2 plus 1 gives 3 and 2 minus 1 gives 1, so the original values come back exactly, with a delay of two samples. This is called perfect reconstruction.

## k2
Strong compression with the block DCT causes two kinds of artifacts. Discontinuities at the block borders are blocking artifacts. Ripples around edges are mosquito noise. The cause is masking or requantization of the transform coefficients. Masking keeps only some of the coefficients. Requantization represents the coefficients with fewer levels.

## k3
In the two-dimensional DWT, the low-frequency LL band is split into four again and again. This framework, which gives a hierarchical representation by splitting a signal into approximation and detail components, is called multiresolution analysis. In the three-level example in the figure, the 32×32 LL3 alone holds 95.9 percent of the energy. The DWT is used in JPEG 2000. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: when an image is strongly compressed with the block DCT, what artifact appears at the block borders? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="Strong block DCT compression: what appears at block borders?" choices="Mosquito noise|Blocking artifacts|Jaggies" answer=2

## wrong1
Not quite. Mosquito noise is a rippling artifact that appears around edges, not at block borders. Steps at the borders are blocking artifacts. Go back to the quiz room of the lecture 9 building and answer again.

## wrong3
Not quite. Jaggies are the jagged diagonal edges that appear when an image is enlarged with nearest-neighbor interpolation, from lecture 7. What appears at block borders with compression is blocking artifacts. Go back to the quiz room of the lecture 9 building and answer again.

## correct
Correct! Discontinuities at the block borders are blocking artifacts.
