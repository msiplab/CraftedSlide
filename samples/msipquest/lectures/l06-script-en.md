## entrance
Welcome to the building of lecture 6, Sampling. A camera turns the continuous intensity of light into discrete pixel values. In this building, you learn that sampling makes the spectrum repeat, the aliasing that downsampling causes, and the imaging that zero insertion causes. Walk to the right to see the slides in order.

## k1
Sampling at a fixed interval makes the spectrum a periodic repetition of the same shape. The period of the repetition is 2 pi divided by the sampling interval. If the sampling interval is small, the copies are far apart. If the sampling interval is too large, the copies overlap. This is called aliasing.

## k2
Downsampling keeps only one sample out of every M samples. M is called the downsampling factor. With M equal to 2, from 2, 2, 2, 3, 4, 4, keeping every other sample gives the output 2, 2, 4. The sampling interval becomes M times larger, and the period of the spectrum shrinks to 1 over M. As a result, aliasing components overlap.

## k3
Zero insertion puts zeros between the samples. With M equal to 2, 2, 2, 4 becomes 2, 0, 2, 0, 4, 0. The sampling interval becomes 1 over M, and the period of the spectrum widens M times, but copies of the original spectrum remain in between. These extra copies are called imaging, and you learn how to suppress them in lecture 7. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: what is it called when the sampling interval is too large and copies of the spectrum overlap? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="Sampling interval too large, spectral copies overlap: what is it?" choices="Imaging|Quantization|Aliasing" answer=3

## wrong1
Not quite. Imaging is the extra copies of the spectrum that appear when zero insertion puts in zeros. Copies overlapping because the sampling interval is too large is aliasing. Go back to the quiz room of the lecture 6 building and answer again.

## wrong2
Not quite. Quantization rounds pixel values to discrete levels. It is a different thing from overlapping copies of the spectrum. Copies overlapping because the sampling interval is too large is aliasing. Go back to the quiz room of the lecture 6 building and answer again.

## correct
Correct! When the sampling interval is too large and copies of the spectrum overlap, it is aliasing.
