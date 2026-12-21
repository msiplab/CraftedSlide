# slide 1
Welcome to lecture 3 of Advanced Topics in Image Processing. Today's theme is image smoothing and sharpening, that is, neighbourhood processing. Learn as you visit the buildings on campus, and make your way to MSIPLab in Engineering Building A. First, head west to the Central Library.
@at place="新大中門" name="Main Gate"

# slide 2
Welcome to the Central Library. In neighbourhood processing, each output pixel is computed from the input pixels around it, its neighbourhood. A 3×3 neighbourhood has nine pixels: the centre, its four sides and its four corners. In this building, we look at neighbourhood processing through vectors.
@at place="新潟大学附属図書館中央図書館" name="Central Library" room="Floor 1" side=east
@hint "West of the Main Gate, at the east entrance of the large library."

# slide 3
Putting several numbers together makes a vector, with a sum and a scalar product. An image can also be seen as a vector, by stacking its pixels into one column. In MATLAB, you write x(:).
@at room="Floor 2"

# slide 4
How similar two vectors are is measured by the inner product. Multiply the elements at the same positions and add them up. It also equals the product of the lengths times the cosine of the angle between them. A cosine near one means the vectors point the same way.
@at room="Floor 3"

# slide 5
Moving averages and moving differences repeat the same computation at every pixel: the inner product of the local array and the filter kernel. The kernel acts as a template whose similarity to the neighbourhood is measured. Now, a quiz.
@at room="Floor 4"
@quiz id=q1 q="What does a moving average repeat at every pixel?" choices="Inner product with the kernel|Sorting the values|Taking the maximum" answer=1
@branch on=q1 correct=slide:7 wrong=slide:6

# slide 6
Not quite. A moving average repeats, at every pixel, the inner product of the local array and the kernel. Sorting and picking the maximum belong to the order statistic filters that come later. From here, head to the Co-op.
@at place="農学部棟" name="Faculty of Agriculture"
@hint "A small detour: the plaza by the Faculty of Agriculture to the north."
@goto slide:7

# slide 7
Welcome to the Co-op. Here are some 3×3 kernels. The average smooths the image, and the Laplacian extracts changes such as edges. The Sobel filters extract horizontal or vertical changes. In MATLAB, try imfilter and fspecial.
@at place="生活協同組合" name="Co-op" room="Floor 1"
@hint "The entrance of the Co-op."

# slide 8
The mean filter outputs the average of the neighbourhood. Edges are blurred, and a larger neighbourhood gives a smoother result. In the example, the top-left output is 18 plus 9 plus 27 plus 9, divided by 9, which is 7.
@at room="Floor 2"

# slide 9
The Gaussian filter is a moving average weighted by the distance from the centre. A larger sigma gives a smoother result. In MATLAB, use fspecial with gaussian, or imgaussfilt.
@at room="Floor 3"

# slide 10
The Laplacian uses second-order differences to extract changes such as edges. Subtracting the Laplacian from the original is the unsharp mask, which gives a sharpened image with emphasized edges. Now, a quiz.
@at room="Floor 4"
@quiz id=q2 q="What is the centre value of the 4-neighbour unsharp mask kernel?" choices="5|−4|1" answer=1
@branch on=q2 correct=slide:12 wrong=slide:11

# slide 11
Not quite. The unsharp mask kernel is the identity kernel, with 1 at the centre, minus the 4-neighbour Laplacian. The centre is 1 minus minus 4, which is 5, and its four neighbours are minus 1. From here, head to the Faculty of Science.
@at place="教育学部棟" name="Faculty of Education"
@hint "A small detour: the plaza by the Faculty of Education to the north."
@goto slide:12

# slide 12
Welcome to the Faculty of Science. A gradient filter first finds vertical and horizontal changes with first-order differences, such as Prewitt or Sobel. Then it computes the magnitude and direction of the gradient at each pixel. This step is nonlinear, and it is often used for edge detection.
@at place="理学部棟" name="Faculty of Science" room="Floor 1"
@hint "The entrance of the Faculty of Science."

# slide 13
An order statistic filter sorts the neighbourhood values and picks the K-th smallest. For 3×3, the first is the minimum filter, the fifth is the median filter, and the ninth is the maximum filter. Because it sorts, it is not linear.
@at room="Floor 2"

# slide 14
The length of a vector is its norm. The standard ℓ2 norm is the square root of the sum of squares. The ℓ1 norm is the sum of absolute values. In MATLAB, use norm.
@at room="Floor 3"

# slide 15
The distance between two vectors is the norm of their difference. Half the sum of squared errors is called a divergence, and it is popular because it is easy to differentiate. The PSNR for image quality is also computed from the mean squared error. Now, a quiz.
@at room="Floor 4"
@quiz id=q3 q="What is the ℓ1 norm of the vector (3, −4)?" choices="7|5|−1" answer=1
@branch on=q3 correct=slide:17 wrong=slide:16

# slide 16
Not quite. The ℓ1 norm is the sum of absolute values, so 3 plus 4 is 7. Five is the ℓ2 norm, the square root of 3 squared plus 4 squared. From here, head to the Graduate School building.
@at place="第1体育館" name="Gymnasium 1"
@hint "A small detour: the plaza by Gymnasium 1."
@goto slide:17

# slide 17
Welcome to the Graduate School building. The mean has a meaning: it is the value that minimizes the sum of squared deviations. So the mean filter is a least-squares estimate in each neighbourhood.
@at place="大学院自然科学研究棟" name="Graduate School of Science and Technology" room="Floor 1"
@hint "The entrance of the Graduate School of Science and Technology."

# slide 18
The median is the value that minimizes the sum of absolute deviations, which we can show with the subdifferential. The median is robust to outliers, so for salt-and-pepper noise the median filter works much better than the mean filter.
@at room="Floor 2"

# slide 19
Filtering needs pixel values outside the image. So we first pad the outside, then filter. The simplest way is zero padding, which fills the outside with zeros.
@at room="Floor 3"

# slide 20
There are other ways to pad: circular padding repeats the image periodically, replica padding copies the boundary pixels, and symmetric padding mirrors the image. All of them are linear maps. In MATLAB, use padarray.
@at room="Floor 4"

# slide 21
Here we compare boundary processing with a large mean filter. Zero padding blurs the edges to black, and circular padding wraps values around from the opposite side. Replica and symmetric padding suppress both. Now, the last quiz.
@at room="Floor 5"
@quiz id=q4 q="Which boundary processing fills the outside periodically with values from the opposite side?" choices="Zero padding|Circular padding|Symmetric padding" answer=2
@branch on=q4 correct=slide:23 wrong=slide:22

# slide 22
Not quite. Filling periodically with values from the opposite side is circular padding. That is why values from the opposite side wrap around at the edges. From here, head to Engineering Building A at last.
@at place="悠久会館" name="Yukyu Kaikan"
@hint "A small detour: the plaza by Yukyu Kaikan to the south."
@goto slide:23

# slide 23
You have reached MSIPLab. Here are the sample codes for checking today's topics in MATLAB: inner product and norm, moving average and Laplacian, gradient, order statistics, and boundary processing.
@at place="工学部　A棟" name="Engineering Building A" room="MSIPLab" side=east
@hint "The east entrance of Engineering Building A."

# slide 24
Finally, the exercise. Read moon.tif, find its ℓ1 norm, compute the Prewitt differences and the magnitude and direction of the gradient, and show them in colour. Well done! You have cleared lecture 3.
@at room="MSIPLab exercise"
