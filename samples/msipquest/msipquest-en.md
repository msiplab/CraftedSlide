# slide 1
Welcome to MSIP Quest. I'm Mippy. This is an adventure to learn image processing in 13 lectures while visiting 13 buildings on the Ikarashi campus. In each building, walk along the slides in the exhibit hall, then answer the quiz in the quiz room at the back. Your answer decides where you go next, and you find out there whether you were right. Answer all 13 quizzes correctly, and a reward awaits you in Engineering Building A. First, head west to the Central Library.
@at place="新大中門" name="Main Gate"
@art home

# slide 2
Welcome to the building of lecture 1, Digital Image Representation. A digital image is represented as an array of numbers. In this building, you learn to see an image as an array, how to compute the amount of data, and the range of pixel values. This is the basis of everything that follows. Walk to the right to see the slides in order.
@at place="新潟大学附属図書館中央図書館" name="Central Library" room="Exhibit hall"
@hint "Lecture 1, Digital Image Representation: the entrance of the Central Library."
@theme library
@art pb

# slide 3
An image can be represented as an array. A grayscale image is a two-dimensional array, and each element is called a pixel. A color image adds a color axis and becomes three-dimensional, and a color video adds a time axis and becomes four-dimensional. In a color image, the set of color components at one position is called a pixel. In volume data, an element is called a voxel.
@at room="Exhibit hall"

# slide 4
The amount of data of an image is the number of bits per element times the number of elements. A 2304×3456 grayscale image with 8 bits per element takes about 8 megabytes. A color image of the same size in double precision, 64 bits per element, takes about 191 megabytes, 24 times as much.
@at room="Exhibit hall"

# slide 5
A pixel value is an integer in a range set by the number of bits. With 8 bits, there are 2 to the power of 8, or 256 levels, from 0 to 255. The largest value is 255, but 0 is included, so a pixel can take 256 values. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 6
Welcome to the quiz room. Here is a quiz: how many values can one pixel of an 8-bit grayscale image take? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q1 q="How many values can an 8-bit pixel take?" choices="256 values|255 values|8 values" answer=1
@branch on=q1 c1=slide:9 c2=slide:7 c3=slide:8

# slide 7
Not quite. 255 is the largest value. The values from 0 to 255 include 0, so there are 256 values. Go back to the quiz room of the lecture 1 building and answer again.
@at place="新潟大学" name="Niigata University"
@hint "The square near Niigata University."
@goto slide:6

# slide 8
Not quite. 8 is the number of bits. 8 bits can represent 2 to the power of 8, or 256 values. Go back to the quiz room of the lecture 1 building and answer again.
@at place="勝利の像" name="Victory Statue"
@hint "The square near the Victory Statue."
@goto slide:6

# slide 9
Welcome to the building of lecture 2, Input and Output of Images. In this building, you learn pixel-wise processing. Just by applying the same transform to every pixel, you can change the brightness of an image and how its values are spread. We look at three things: the power-law transform, histogram equalization, and how to represent color. Walk to the right to see the slides in order.
@at place="農学部棟" name="Faculty of Agriculture" room="Exhibit hall"
@hint "Lecture 2, Input and Output of Images: the entrance of the Faculty of Agriculture."
@theme moss
@art da
@correct "Correct! An 8-bit pixel takes 256 values, from 0 to 255."

# slide 10
The power-law transform raises a pixel value between 0 and 1 to the power of gamma. When gamma is less than 1, the image gets brighter; when it is greater than 1, darker. With 256 levels, a pixel of value 64 becomes 128 for gamma 0.5, and 16 for gamma 2.
@at room="Exhibit hall"

# slide 11
Histogram equalization builds a lookup table automatically from the histogram. It uses the cumulative sum of the relative frequencies of the values, added up from the smallest value. No parameter like gamma is needed. The aim is to bring a distribution of values gathered in the dark range closer to a uniform distribution.
@at room="Exhibit hall"

# slide 12
Seen along the gray axis, the RGB cube shows red, green and blue 120 degrees apart. The hue of HSV is this angle. Saturation is the purity of the color, and grows away from gray. Value is the largest of the three components. Hue is an angle, so 0 and 1 are the same red. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 13
Welcome to the quiz room. Here is a quiz: in the power-law transform, what happens to the image when gamma is less than 1? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q2 q="Power-law transform: what happens when gamma is less than 1?" choices="Image gets darker|Becomes uniform|Image gets brighter" answer=3
@branch on=q2 c1=slide:14 c2=slide:15 c3=slide:16

# slide 14
Not quite. The image gets darker when gamma is greater than 1. When gamma is less than 1, the image gets brighter; for example, 64 becomes 128. Go back to the quiz room of the lecture 2 building and answer again.
@at place="情報基盤センター" name="Information Center"
@hint "The square near the Information Center."
@goto slide:13

# slide 15
Not quite. Bringing the distribution of values close to a uniform distribution is histogram equalization, which builds a lookup table from the cumulative sum. In the power-law transform, gamma less than 1 makes the image brighter. Go back to the quiz room of the lecture 2 building and answer again.
@at place="第1学生食堂" name="Cafeteria 1"
@hint "The square near Cafeteria 1."
@goto slide:13

# slide 16
Welcome to the building of lecture 3, Image Smoothing and Sharpening. In this building, you learn processing that decides each output pixel from the values in the neighborhood of the input pixel. We look at three things: smoothing with an averaging filter, sharpening with unsharp masking, and order-statistic filters, which decide the output by the ranks of the neighborhood values. Walk to the right to see the slides in order.
@at place="生活協同組合" name="Co-op" room="Exhibit hall"
@hint "Lecture 3, Image Smoothing and Sharpening: the entrance of the Co-op."
@theme oak
@art mt
@correct "Correct! In the power-law transform, gamma less than 1 makes the image brighter."

# slide 17
An averaging filter repeats the same computation at every pixel: the inner product of the neighborhood values and the weights called the filter kernel. A 3×3 averaging filter adds the nine values and divides by nine. In this example, the output is 15. It reduces noise and blurs the image smoothly.
@at room="Exhibit hall"

# slide 18
The Laplacian, a second-order difference, extracts changes such as edges. Subtracting the Laplacian from the original image is unsharp masking. With four neighbors, the filter kernel has 5 at the center and minus 1 above, below, left and right. The edges are enhanced, and the image looks sharper.
@at room="Exhibit hall"

# slide 19
An order-statistic filter sorts the neighborhood values in ascending order and outputs the K-th value. For 3×3, the 1st gives the minimum filter, the 5th the median filter, and the 9th the maximum filter. It does not keep sums, so it is a nonlinear filter. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 20
Welcome to the quiz room. Here is a quiz: a 3×3 median filter sorts the neighborhood values in ascending order. Which value does it output? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q3 q="Which sorted value does a 3×3 median filter output?" choices="1st|5th|9th" answer=2
@branch on=q3 c1=slide:21 c2=slide:23 c3=slide:22

# slide 21
Not quite. Outputting the 1st value is the minimum filter, which makes dark areas grow. The middle of the nine values of 3×3 is the 5th. Go back to the quiz room of the lecture 3 building and answer again.
@at place="トレーニング施設" name="Training Facility"
@hint "The square near the Training Facility."
@goto slide:20

# slide 22
Not quite. Outputting the 9th value is the maximum filter, which makes bright areas grow. The middle of the nine values of 3×3 is the 5th. Go back to the quiz room of the lecture 3 building and answer again.
@at place="情報基盤センター" name="Information Center"
@hint "The square near the Information Center."
@goto slide:20

# slide 23
Welcome to the building of lecture 4, Linear Shift-Invariant Systems. Filters like the average and the Laplacian in the previous lecture can all be treated together as linear shift-invariant systems. In this building, you learn linearity and shift invariance, the impulse response and convolution, and how to represent a system as a matrix. Walk to the right to see the slides in order.
@at place="教育学部棟" name="Faculty of Education" room="Exhibit hall"
@hint "Lecture 4, Linear Shift-Invariant Systems: the entrance of the Faculty of Education."
@theme birch
@art lec
@correct "Correct! A 3×3 median filter outputs the 5th of the values sorted in ascending order."

# slide 24
A system is a mapping that takes an array and returns an array. Linearity means that if you put in a weighted sum of inputs, the output is the same weighted sum of the outputs. Shift invariance means that if you shift the input, the output shifts by the same amount. A system with both is a linear shift-invariant system.
@at room="Exhibit hall"

# slide 25
The output for a unit impulse, which is 1 only at the origin, is called the impulse response. The output of a linear shift-invariant system is the convolution of the input and the impulse response. For example, convolving 1, 2, 3 with an impulse response of three one-thirds gives one-third, 1, 2, five-thirds, and 1. The system is characterized by its impulse response.
@at room="Exhibit hall"

# slide 26
A linear system, even one that is not shift-invariant, can always be written as a matrix. This is the matrix representation. Stack the image column by column, from top to bottom, into a column vector. Then the output is a matrix times a vector. Each column of the matrix is the response to an image with a single 1, that is, a standard basis array. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 27
Welcome to the quiz room. Here is a quiz: what single thing determines how a linear shift-invariant system works? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q4 q="What alone determines a linear shift-invariant system?" choices="Impulse response|Histogram|Neighborhood median" answer=1
@branch on=q4 c1=slide:30 c2=slide:28 c3=slide:29

# slide 28
Not quite. A histogram shows the distribution of pixel values; it does not determine how a system works. What determines a linear shift-invariant system is its output for an impulse, that is, the impulse response. Go back to the quiz room of the lecture 4 building and answer again.
@at place="武道場" name="Budo Hall"
@hint "The square near the Budo Hall."
@goto slide:27

# slide 29
Not quite. The neighborhood median is not linear. The medians of 9, 0, 0 and of 0, 0, 9 are both 0, but the median of their sum, 9, 0, 9, is 9. A linear shift-invariant system is a convolution with the impulse response. Go back to the quiz room of the lecture 4 building and answer again.
@at place="トレーニング施設" name="Training Facility"
@hint "The square near the Training Facility."
@goto slide:27

# slide 30
Welcome to the building of lecture 5, Fourier Analysis. Fourier analysis looks at an image as a combination of sinusoids of various directions and frequencies. In this building, you learn how to split a signal into sinusoids, that convolution becomes multiplication per frequency, and that waves in images have a direction and a fineness. Walk to the right to see the slides in order.
@at place="理学部棟" name="Faculty of Science" room="Exhibit hall"
@hint "Lecture 5, Fourier Analysis: the entrance of the Faculty of Science."
@theme quartz
@art pbb
@correct "Correct! A linear shift-invariant system is characterized by its impulse response, and its output is the convolution with the impulse response."

# slide 31
A signal can be split into a superposition of sinusoids. Adding a slow wave and a fast wave makes one signal. The distribution of how much of each frequency a signal contains is called the frequency spectrum. The frequency spectrum can be viewed as the amplitude spectrum, the size of each wave, and the phase spectrum, the shift of each wave.
@at room="Exhibit hall"

# slide 32
The Fourier transform of the impulse response is called the frequency response. Convolution in the spatiotemporal domain becomes, in the frequency domain, the product of the frequency response and the input spectrum. In other words, a filter boosts or attenuates each frequency. In the figure, the higher the frequency, the more it is attenuated.
@at room="Exhibit hall"

# slide 33
Waves in images have not only a frequency but also a direction. A wave oscillates along its angular frequency vector, and its stripes are perpendicular to that direction. The longer the angular frequency vector, the finer the stripes. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 34
Welcome to the quiz room. Here is a quiz: what does convolution in the spatiotemporal domain become in the frequency domain? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q5 q="What does convolution in the spatiotemporal domain become in the frequency domain?" choices="Sum of spectra|Product of spectra|Shuffled frequencies" answer=2
@branch on=q5 c1=slide:35 c2=slide:37 c3=slide:36

# slide 35
Not quite. A sum of spectra comes from adding two signals. Convolution becomes, in the frequency domain, the product of the frequency response and the input spectrum. Go back to the quiz room of the lecture 5 building and answer again.
@at place="総合研究棟（環境・エネルギー系）" name="Research Bldg. (Env. & Energy)"
@hint "The square near the Research Bldg. (Env. & Energy)."
@goto slide:34

# slide 36
Not quite. Convolution does not reorder the frequencies. Each frequency stays in place, and its size changes by the frequency response it is multiplied by. Go back to the quiz room of the lecture 5 building and answer again.
@at place="第２テニスコート" name="Tennis Court 2"
@hint "The square near Tennis Court 2."
@goto slide:34

# slide 37
Welcome to the building of lecture 6, Sampling. A camera turns the continuous intensity of light into discrete pixel values. In this building, you learn that sampling makes the spectrum repeat, the aliasing that downsampling causes, and the imaging that zero insertion causes. Walk to the right to see the slides in order.
@at place="産学連携共同研究棟２号棟" name="Industry Collaboration Bldg." room="Exhibit hall"
@hint "Lecture 6, Sampling: the entrance of the Industry Collaboration Bldg."
@theme copper
@art ct
@correct "Correct! Convolution in the spatiotemporal domain becomes, in the frequency domain, the product of the frequency response and the input spectrum."

# slide 38
Sampling at a fixed interval makes the spectrum a periodic repetition of the same shape. The period of the repetition is 2 pi divided by the sampling interval. If the sampling interval is small, the copies are far apart. If the sampling interval is too large, the copies overlap. This is called aliasing.
@at room="Exhibit hall"

# slide 39
Downsampling keeps only one sample out of every M samples. M is called the downsampling factor. With M equal to 2, from 2, 2, 2, 3, 4, 4, keeping every other sample gives the output 2, 2, 4. The sampling interval becomes M times larger, and the period of the spectrum shrinks to 1 over M. As a result, aliasing components overlap.
@at room="Exhibit hall"

# slide 40
Zero insertion puts zeros between the samples. With M equal to 2, 2, 2, 4 becomes 2, 0, 2, 0, 4, 0. The sampling interval becomes 1 over M, and the period of the spectrum widens M times, but copies of the original spectrum remain in between. These extra copies are called imaging, and you learn how to suppress them in lecture 7. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 41
Welcome to the quiz room. Here is a quiz: what is it called when the sampling interval is too large and copies of the spectrum overlap? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q6 q="Sampling interval too large, spectral copies overlap: what is it?" choices="Imaging|Quantization|Aliasing" answer=3
@branch on=q6 c1=slide:42 c2=slide:43 c3=slide:44

# slide 42
Not quite. Imaging is the extra copies of the spectrum that appear when zero insertion puts in zeros. Copies overlapping because the sampling interval is too large is aliasing. Go back to the quiz room of the lecture 6 building and answer again.
@at place="総合研究棟（環境・エネルギー系）" name="Research Bldg. (Env. & Energy)"
@hint "The square near the Research Bldg. (Env. & Energy)."
@goto slide:41

# slide 43
Not quite. Quantization rounds pixel values to discrete levels. It is a different thing from overlapping copies of the spectrum. Copies overlapping because the sampling interval is too large is aliasing. Go back to the quiz room of the lecture 6 building and answer again.
@at place="第２テニスコート" name="Tennis Court 2"
@hint "The square near Tennis Court 2."
@goto slide:41

# slide 44
Welcome to the building of lecture 7, Geometric Image Processing. You learn resampling, which makes images smaller or larger. In this building, you learn the decimator, which applies an anti-aliasing filter before downsampling, the interpolator, which applies an interpolation filter after zero insertion, and bilinear interpolation, which interpolates an image vertically and then horizontally. Walk to the right to see the slides in order.
@at place="総合研究棟（生命・環境系）" name="Research Bldg. (Life & Env.)" room="Exhibit hall"
@hint "Lecture 7, Geometric Image Processing: the entrance of the Research Bldg. (Life & Env.)."
@theme ocean
@art ls
@correct "Correct! When the sampling interval is too large and copies of the spectrum overlap, it is aliasing."

# slide 45
A decimator combines an anti-aliasing filter with downsampling. The ideal filter passes only 1 over M of the frequency band. Then, even if you keep only one of every M samples, the aliasing components do not overlap. In other words, the filter before downsampling suppresses aliasing.
@at room="Exhibit hall"

# slide 46
An interpolator combines zero insertion with an interpolation filter. Inserting zeros makes extra copies of the spectrum appear, that is, imaging, and the interpolation filter suppresses them. For example, linear interpolation of 2, 0, 4, 0, 6 gives 2, 3, 4, 5, 6. To make up for the inserted zeros, the DC gain is set to M.
@at room="Exhibit hall"

# slide 47
For images, one-dimensional interpolation is applied vertically and then horizontally. Linear interpolation in both directions is bilinear interpolation. With nearest-neighbor interpolation, diagonal edges become jagged, which is called jaggies. Bilinear interpolation keeps the original pixels and fills the pixels in between with averages of their neighbors, so it reduces jaggies. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 48
Welcome to the quiz room. Here is a quiz: in decimation, what is the role of the filter applied before downsampling? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q7 q="In decimation, what does the filter before downsampling do?" choices="Suppress aliasing|Suppress imaging|Enhance edges" answer=1
@branch on=q7 c1=slide:51 c2=slide:49 c3=slide:50

# slide 49
Not quite. Suppressing imaging is the role of the interpolation filter applied after inserting zeros. In decimation, the filter before downsampling narrows the passband to suppress aliasing. Go back to the quiz room of the lecture 7 building and answer again.
@at place="工学部碑" name="Engineering Monument"
@hint "The square near the Engineering Monument."
@goto slide:48

# slide 50
Not quite. The filter before downsampling passes only low frequencies; it blurs. That is the opposite of edge enhancement, which boosts high frequencies. Go back to the quiz room of the lecture 7 building and answer again.
@at place="工学部プレハブ棟" name="Engineering Prefab Bldg."
@hint "The square near the Engineering Prefab Bldg."
@goto slide:48

# slide 51
Welcome to the building of lecture 8, Discrete Cosine Transforms. Image transforms are important tools for compression, restoration and recognition. In this building, you learn that a transform decorrelates neighboring pixels, that an image can be written as a sum of basis images, and that block DCT coefficients gather at the top left. Walk to the right to see the slides in order.
@at place="災害・復興化学研究所" name="Disaster Research Institute" room="Exhibit hall"
@hint "Lecture 8, Discrete Cosine Transforms: the entrance of the Disaster Research Institute."
@theme deepslate
@art dp
@correct "Correct! The filter before downsampling suppresses aliasing."

# slide 52
Neighboring pixels take similar values. If you plot pairs of pixels as points, the points line up along the diagonal. In natural images, the correlation coefficient of neighboring pixels is about 0.95. After multiplying by the matrix H2, the points line up along the horizontal axis, and the correlation becomes almost 0. This is called decorrelation. Multiplying by H2 rotates the axes by 45 degrees and also includes a reflection of one axis. With decorrelation, the variance gathers in a few coefficients.
@at room="Exhibit hall"

# slide 53
Basis vectors extended to two dimensions are basis images. A basis image is the tensor product, that is, the outer product, of a vertical and a horizontal basis vector. Any image can be written as a sum of basis images multiplied by coefficients. The 2×2 image in the example has the coefficients 6, minus 2, minus 4 and 0. The array of these coefficients is the expansion coefficients.
@at room="Exhibit hall"

# slide 54
In JPEG, the image is split into 8×8 blocks, and each block gets a discrete cosine transform, a DCT. Large coefficients gather at the top left of each block, near DC. Even keeping only the largest 5 percent of the coefficients, the PSNR is 27.33 decibels. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 55
Welcome to the quiz room. Here is a quiz: in an 8×8 block DCT, where in the block do the large coefficients gather? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q8 q="8×8 block DCT: where do the large coefficients gather?" choices="Bottom right, high|Center of block|Top left, near DC" answer=3
@branch on=q8 c1=slide:56 c2=slide:57 c3=slide:58

# slide 56
Not quite. The bottom right holds the high-frequency coefficients. In an image whose neighboring pixels are similar, high-frequency coefficients are small. Go back to the quiz room of the lecture 8 building and answer again.
@at place="武道場" name="Budo Hall"
@hint "The square near the Budo Hall."
@goto slide:55

# slide 57
Not quite. The coefficients are arranged from low to high frequency, and the center of the block holds middle frequencies. The large coefficients gather at the top left, near DC. Go back to the quiz room of the lecture 8 building and answer again.
@at place="工学部碑" name="Engineering Monument"
@hint "The square near the Engineering Monument."
@goto slide:55

# slide 58
Welcome to the building of lecture 9, Discrete Wavelet Transforms. A filter bank, which combines filters and downsampling, can split a signal and put it back together. In this building, you learn how splitting into average and difference can be undone, the artifacts of block transforms, and the discrete wavelet transform, the DWT, with multiresolution. Walk to the right to see the slides in order.
@at place="第1体育館" name="Gymnasium 1" room="Exhibit hall"
@hint "Lecture 9, Discrete Wavelet Transforms: the entrance of Gymnasium 1."
@theme desert
@art pbi
@correct "Correct! The large block DCT coefficients gather at the top left of each block, near DC."

# slide 59
An analysis filter bank splits the input into an average and a difference, and downsamples each by 2. The average is a coarse approximation, and the difference is the fine detail. For example, for the pair 3 and 1, the average is 2 and half the difference is 1. In the synthesis filter bank, 2 plus 1 gives 3 and 2 minus 1 gives 1, so the original values come back exactly, with a delay of two samples. This is called perfect reconstruction.
@at room="Exhibit hall"

# slide 60
Strong compression with the block DCT causes two kinds of artifacts. Discontinuities at the block borders are blocking artifacts. Ripples around edges are mosquito noise. The cause is masking or requantization of the transform coefficients. Masking keeps only some of the coefficients. Requantization represents the coefficients with fewer levels.
@at room="Exhibit hall"

# slide 61
In the two-dimensional DWT, the low-frequency LL band is split into four again and again. This framework, which gives a hierarchical representation by splitting a signal into approximation and detail components, is called multiresolution analysis. In the three-level example in the figure, the 32×32 LL3 alone holds 95.9 percent of the energy. The DWT is used in JPEG 2000. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 62
Welcome to the quiz room. Here is a quiz: when an image is strongly compressed with the block DCT, what artifact appears at the block borders? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q9 q="Strong block DCT compression: what appears at block borders?" choices="Mosquito noise|Blocking artifacts|Jaggies" answer=2
@branch on=q9 c1=slide:63 c2=slide:65 c3=slide:64

# slide 63
Not quite. Mosquito noise is a rippling artifact that appears around edges, not at block borders. Steps at the borders are blocking artifacts. Go back to the quiz room of the lecture 9 building and answer again.
@at place="学生会館" name="Student Hall"
@hint "The square near the Student Hall."
@goto slide:62

# slide 64
Not quite. Jaggies are the jagged diagonal edges that appear when an image is enlarged with nearest-neighbor interpolation, from lecture 7. What appears at block borders with compression is blocking artifacts. Go back to the quiz room of the lecture 9 building and answer again.
@at place="トレーニング施設" name="Training Facility"
@hint "The square near the Training Facility."
@goto slide:62

# slide 65
Welcome to the building of lecture 10, Redundant Transforms. A transform with more coefficients than pixels is called a redundant transform. In this building, you learn that a redundant dictionary has infinitely many coefficients, the solution with the least sum of squares, and the solution with the least sum of absolute values. Walk to the right to see the slides in order.
@at place="第2体育館・第3体育館" name="Gymnasiums 2 & 3" room="Exhibit hall"
@hint "Lecture 10, Redundant Transforms: the entrance of Gymnasiums 2 & 3."
@theme brick
@art it
@correct "Correct! Discontinuities at the block borders are blocking artifacts."

# slide 66
In a redundant dictionary, the number of atoms L is larger than the number of pixels N. As an example, let us represent one pixel with two atoms. There are any number of coefficients, on the green line, for which two-thirds times s0 plus one-third times s1 equals one-half. With infinitely many coefficients, the question is which one to choose.
@at room="Exhibit hall"

# slide 67
The first choice is the solution with the least energy, that is, the least sum of squares of the coefficients. It is the point where a circle around the origin just touches the line, with coefficients 0.6 and 0.3. This solution is given by the pseudo-inverse. However, two nonzero coefficients remain.
@at room="Exhibit hall"

# slide 68
The other is the solution with the least sum of absolute values of the coefficients. The point where a diamond touches the line lies on an axis, with coefficients 0.75 and 0. It is a sparse solution with only one nonzero coefficient. This method is called basis pursuit, and it can be solved by linear programming. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 69
Welcome to the quiz room. Here is a quiz: which method minimizes the sum of absolute values of the coefficients? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q10 q="Which method minimizes the sum of absolute values of the coefficients?" choices="Basis pursuit|Pseudo-inverse|Matching pursuit" answer=1
@branch on=q10 c1=slide:72 c2=slide:70 c3=slide:71

# slide 70
Not quite. The pseudo-inverse gives the solution with the least sum of squares, the point the circle touches in the figure. Minimizing the sum of absolute values is basis pursuit, which finds the point the diamond touches. Go back to the quiz room of the lecture 10 building and answer again.
@at place="第三食堂" name="Cafeteria 3"
@hint "The square near Cafeteria 3."
@goto slide:69

# slide 71
Not quite. Matching pursuit is a greedy method that picks, one at a time, the atom with the least error. It is used to reduce the number of nonzero coefficients. Minimizing the sum of absolute values is basis pursuit. Go back to the quiz room of the lecture 10 building and answer again.
@at place="学生会館" name="Student Hall"
@hint "The square near the Student Hall."
@goto slide:69

# slide 72
Welcome to the building of lecture 11, Image Denoising. Noise is random, so it cannot be removed by subtracting it from the observation. In this building, you learn to think of denoising as MAP estimation, soft thresholding, which removes small coefficients, and ISTA, which solves the problem iteratively. Walk to the right to see the slides in order.
@at place="大学院自然科学研究棟" name="Natural Science Bldg." room="Exhibit hall"
@hint "Lecture 11, Image Denoising: the entrance of the Natural Science Bldg."
@theme amethyst
@art pbd
@correct "Correct! The method that minimizes the sum of absolute values of the coefficients is basis pursuit."

# slide 73
Noise added to the original image gives a grainy observation. Because the noise is random, it cannot be removed by subtraction. Instead, we use the estimate that maximizes the posterior probability, that is, MAP estimation. It becomes the problem of minimizing the sum of a fidelity term, for closeness to the observation, and a regularization term, for prior knowledge about the coefficients.
@at room="Exhibit hall"

# slide 74
The coefficients of an image are sparse: they gather in a few large coefficients. The coefficients of noise, on the other hand, spread everywhere. With 1-norm regularization and an orthogonal dictionary, the answer is found coefficient by coefficient. Coefficients whose absolute value is at most lambda become 0, and larger ones move toward 0 by lambda. This is soft thresholding.
@at room="Exhibit hall"

# slide 75
For a general dictionary, the proximal gradient method solves the problem iteratively. It takes one step along the gradient of the fidelity term, then applies the proximal operator of the regularization term. The proximal operator of the 1-norm is soft thresholding. This method is called ISTA. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 76
Welcome to the quiz room. Here is a quiz: what kind of operation is the proximal operator of the 1-norm? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q11 q="What is the proximal operator of the 1-norm?" choices="Hard thresholding|Soft thresholding|Averaging filter" answer=2
@branch on=q11 c1=slide:77 c2=slide:79 c3=slide:78

# slide 77
Not quite. Hard thresholding sets small coefficients to 0 and keeps large ones as they are. The proximal operator of the 1-norm is soft thresholding, which also shrinks large coefficients by lambda. Go back to the quiz room of the lecture 11 building and answer again.
@at place="工学部碑" name="Engineering Monument"
@hint "The square near the Engineering Monument."
@goto slide:76

# slide 78
Not quite. An averaging filter is a linear filter that averages nearby values. The proximal operator of the 1-norm is soft thresholding, which shrinks the coefficients one by one. Go back to the quiz room of the lecture 11 building and answer again.
@at place="第２テニスコート" name="Tennis Court 2"
@hint "The square near Tennis Court 2."
@goto slide:76

# slide 79
Welcome to the building of lecture 12, Image Restoration. We deal with the problem of estimating the original image from an observation with blur and noise. In this building, you learn the observation model, how regularization keeps noise from blowing up, and the measurement matrix for each problem. Walk to the right to see the slides in order.
@at place="総合研究棟（情報理工系）" name="Research Bldg. (Info. Sci. & Eng.)" room="Exhibit hall"
@hint "Lecture 12, Image Restoration: the entrance of the Research Bldg. (Info. Sci. & Eng.)."
@theme blackstone
@art rcs
@correct "Correct! The proximal operator of the 1-norm is soft thresholding."

# slide 80
The original image x, multiplied by the measurement matrix H, plus noise w, gives the observation v. As an equation, v equals H x plus w. Finding the original image x from the observation v is called an inverse problem. In this lecture, we look at many kinds of restoration with this single equation.
@at room="Exhibit hall"

# slide 81
If deblurring is solved directly by least squares, the frequencies weakened by the blur are boosted strongly, and the noise blows up. So we add a regularization term to limit the gain. The Wiener filter is a typical example. In the example, the PSNR improved from minus 104 decibels with least squares to 23.6 decibels with the Wiener filter.
@at room="Exhibit hall"

# slide 82
The form of the measurement matrix H depends on the problem. For denoising, it is the identity matrix; for deblurring, a convolution. For super-resolution, it is blur and downsampling. Inpainting uses missing pixels, and compressed sensing uses a random projection with downsampling. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 83
Welcome to the quiz room. Here is a quiz: what does the measurement matrix H of super-resolution represent? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q12 q="What does the measurement matrix H of super-resolution represent?" choices="Missing pixels|Random projection|Blur, downsampling" answer=3
@branch on=q12 c1=slide:84 c2=slide:85 c3=slide:86

# slide 84
Not quite. Missing pixels are represented by the measurement matrix of inpainting. The measurement matrix of super-resolution is blur and downsampling, which observes a small, coarse image. Go back to the quiz room of the lecture 12 building and answer again.
@at place="工学部　D1棟" name="Engineering Bldg. D1"
@hint "The square near Engineering Bldg. D1."
@goto slide:83

# slide 85
Not quite. A random projection, combined with downsampling, is used for the observation in compressed sensing. In super-resolution, the observation is a coarse image, blurred and then downsampled. Go back to the quiz room of the lecture 12 building and answer again.
@at place="工学部プレハブ棟" name="Engineering Prefab Bldg."
@hint "The square near the Engineering Prefab Bldg."
@goto slide:83

# slide 86
Welcome to the building of lecture 13, Dictionary Learning. So far, we fixed a dictionary first and then found the coefficients. In this last lecture, we learn the dictionary itself, together with the coefficients, from example images. In this building, you learn the KLT, k-SVD, and convolutional dictionaries. Walk to the right to see the slides in order.
@at place="悠久会館" name="Yukyu Kaikan" room="Exhibit hall"
@hint "Lecture 13, Dictionary Learning: the entrance of Yukyu Kaikan."
@theme end
@art pj
@correct "Correct! The measurement matrix of super-resolution represents blur and downsampling."

# slide 87
The KLT, that is, principal component analysis, is the optimal orthogonal dictionary for the data. The data are centered first, by subtracting the mean. The KLT is then found by the eigendecomposition of the covariance matrix of the data, arranging the eigenvectors in decreasing order of eigenvalue. As in the figure, the direction in which the data spread most becomes the first basis vector. A few basis vectors can approximate the data.
@at room="Exhibit hall"

# slide 88
k-SVD learns the dictionary and the coefficients together, with at most K nonzero coefficients. It alternates two steps: the sparse approximation step, which fixes the dictionary and finds the coefficients, and the dictionary update step, which fixes the atoms one by one with the SVD.
@at room="Exhibit hall"

# slide 89
Convolutional dictionary learning learns a synthesis filter bank, that is, a convolutional synthesis dictionary. Unlike a block-wise dictionary, the filters can straddle the block borders, which overcomes the discontinuities at block boundaries. The filters are placed with a stride equal to the block width. It also alternates the sparse approximation step and the dictionary update step. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 90
Welcome to the quiz room. Here is a quiz: in k-SVD, which step alternates with the sparse approximation step? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q13 q="In k-SVD, which step alternates with sparse approximation?" choices="Dictionary update|Eigendecomposition|Soft thresholding" answer=1
@branch on=q13 c1=slide:93 c2=slide:91 c3=slide:92

# slide 91
Not quite. Eigendecomposition is how the dictionary of the KLT, that is, principal component analysis, is found. k-SVD alternates the sparse approximation step and the dictionary update step. Go back to the quiz room of the lecture 13 building and answer again.
@at place="工学部　D1棟" name="Engineering Bldg. D1"
@hint "The square near Engineering Bldg. D1."
@goto slide:90

# slide 92
Not quite. Soft thresholding is the operation used to find the coefficients in ISTA. k-SVD alternates the sparse approximation step and the dictionary update step, which fixes the atoms one by one. Go back to the quiz room of the lecture 13 building and answer again.
@at place="工学部プレハブ棟" name="Engineering Prefab Bldg."
@hint "The square near the Engineering Prefab Bldg."
@goto slide:90

# slide 93
Correct! k-SVD alternates the sparse approximation step and the dictionary update step. You have now visited all 13 buildings. Congratulations! Welcome to the goal of MSIP Quest. Look to your right. It is a golden doctoral cap with the MSIP Lab logo, a reward for you, who learned all 13 lectures of image processing. This is Engineering Building A, the home of MSIP Lab. You can visit our lab's website from the QR code on the slide. This is the end of MSIP Quest. Well done!
@at place="工学部　A棟" name="Engineering Building A" room="Goal Room"
@hint "The entrance of the goal, Engineering Building A. Look for the beam of light."
@trophy
@qr msiplab url="https://www.eng.niigata-u.ac.jp/~msiplab/" label="Visit the lab website"
