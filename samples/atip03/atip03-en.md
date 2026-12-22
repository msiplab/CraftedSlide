# slide 1
Welcome to lecture 3 of Advanced Topics in Image Processing. I'm Mippy. Today's theme is image smoothing and sharpening, that is, neighbourhood processing. In each building, walk along the slides in the exhibit hall, then answer the quiz in the quiz room at the back. Your answer decides where you go next, and you find out there whether you were right. Your goal is MSIPLab in Engineering Building A. First, head west to the Central Library.
@at place="新大中門" name="Main Gate"
@art home

# slide 2
Welcome to the Central Library. In neighbourhood processing, each output pixel is computed from the input pixels around it, its neighbourhood. A 3×3 neighbourhood has nine pixels: the centre, its four sides and its four corners. In this hall, we look at neighbourhood processing through vectors. Walk to the right to see the slides in order.
@at place="新潟大学附属図書館中央図書館" name="Central Library" room="Exhibit hall" side=east
@hint "The east entrance of the large library."
@art pb

# slide 3
Putting several numbers together makes a vector, with a sum and a scalar product. An image can also be seen as a vector, by stacking its pixels into one column. In MATLAB, you write x(:).
@at room="Exhibit hall"
@art pbb

# slide 4
How similar two vectors are is measured by the inner product. Multiply the elements at the same positions and add them up. It also equals the product of the lengths times the cosine of the angle between them. A cosine near one means the vectors point the same way.
@at room="Exhibit hall"

# slide 5
Moving averages and moving differences repeat the same computation at every pixel: the inner product of the local array and the filter kernel. The kernel acts as a template whose similarity to the neighbourhood is measured. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 6
Welcome to the quiz room. Here is a quiz: what does a moving average repeat at every pixel? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@at room="Quiz room"
@quiz id=q1 q="What does a moving average repeat at every pixel?" choices="Kernel inner product|Sorting the values|Taking the maximum" answer=1
@branch on=q1 c1=slide:9 c2=slide:7 c3=slide:8
@art asl

# slide 7
Not quite. Sorting the neighbourhood values is what the order statistic filters do, which come later. A moving average repeats, at every pixel, the inner product of the local array and the kernel. Go back to the quiz room of the Central Library and answer again.
@at place="農学部棟" name="Faculty of Agriculture"
@goto slide:6
@art da

# slide 8
Not quite. Taking the maximum of the neighbourhood is the maximum filter, one of the order statistic filters. A moving average is the inner product with the kernel. Go back to the quiz room of the Central Library and answer again.
@at place="第1学生食堂" name="Cafeteria 1"
@goto slide:6
@art dp

# slide 9
Correct! A moving average repeats the local inner product with the kernel. Welcome to the Co-op. Here are some 3×3 kernels. The average smooths the image, and the Laplacian extracts changes such as edges. The Sobel filters extract horizontal or vertical changes. In MATLAB, try imfilter and fspecial.
@at place="生活協同組合" name="Co-op" room="Exhibit hall"
@hint "The entrance of the Co-op."
@art mt

# slide 10
The mean filter outputs the average of the neighbourhood. Edges are blurred, and a larger neighbourhood gives a smoother result. In the example, the top-left output is 18 plus 9 plus 27 plus 9, divided by 9, which is 7.
@at room="Exhibit hall"
@art lec

# slide 11
The Gaussian filter is a moving average weighted by the distance from the centre. A larger sigma gives a smoother result. In MATLAB, use fspecial with gaussian, or imgaussfilt.
@at room="Exhibit hall"

# slide 12
The Laplacian uses second-order differences to extract changes such as edges. Subtracting the Laplacian from the original is the unsharp mask, which gives a sharpened image with emphasized edges. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 13
Welcome to the quiz room. Here is a quiz: what is the centre value of the 4-neighbour unsharp mask kernel? Choose an answer and go to its place.
@at room="Quiz room"
@quiz id=q2 q="What is the centre value of the 4-neighbour unsharp mask kernel?" choices="5|−4|1" answer=1
@branch on=q2 c1=slide:16 c2=slide:14 c3=slide:15
@art vs

# slide 14
Not quite. Minus 4 is the centre of the 4-neighbour Laplacian. The unsharp mask subtracts the Laplacian from the identity kernel, so its centre is 1 minus minus 4. Go back to the quiz room of the Co-op and answer again.
@at place="教育学部棟" name="Faculty of Education"
@goto slide:13
@art ls

# slide 15
Not quite. One is the centre of the identity kernel, which does nothing. Subtracting the 4-neighbour Laplacian changes the centre. Go back to the quiz room of the Co-op and answer again.
@at place="第1体育館" name="Gymnasium 1"
@goto slide:13
@art ev

# slide 16
Correct! The centre of the unsharp mask is 1 minus minus 4, which is 5. Welcome to the Faculty of Science. A gradient filter first finds vertical and horizontal changes with first-order differences, such as Prewitt or Sobel. Then it computes the magnitude and direction of the gradient at each pixel. This step is nonlinear, and it is often used for edge detection.
@at place="理学部棟" name="Faculty of Science" room="Exhibit hall"
@hint "The entrance of the Faculty of Science."
@art it

# slide 17
An order statistic filter sorts the neighbourhood values and picks the K-th smallest. For 3×3, the first is the minimum filter, the fifth is the median filter, and the ninth is the maximum filter. Because it sorts, it is not linear.
@at room="Exhibit hall"
@art tp

# slide 18
The length of a vector is its norm. The standard ℓ2 norm is the square root of the sum of squares. The ℓ1 norm is the sum of absolute values. In MATLAB, use norm.
@at room="Exhibit hall"

# slide 19
The distance between two vectors is the norm of their difference. Half the sum of squared errors is called a divergence, and it is popular because it is easy to differentiate. The PSNR for image quality is also computed from the mean squared error. Go through the door on the right to the quiz room.
@at room="Exhibit hall"

# slide 20
Welcome to the quiz room. Here is a quiz: what is the ℓ1 norm of the vector 3, minus 4? Choose an answer and go to its place.
@at room="Quiz room"
@quiz id=q3 q="What is the ℓ1 norm of the vector (3, −4)?" choices="7|5|−1" answer=1
@branch on=q3 c1=slide:23 c2=slide:21 c3=slide:22
@art slc

# slide 21
Not quite. Five is the ℓ2 norm, the square root of 3 squared plus 4 squared. The ℓ1 norm is the sum of absolute values. Go back to the quiz room of the Faculty of Science and answer again.
@at place="武道場" name="Budo Hall"
@goto slide:20
@art co

# slide 22
Not quite. A norm is a length, so it is never negative. The ℓ1 norm is the sum of absolute values. Go back to the quiz room of the Faculty of Science and answer again.
@at place="総合研究棟（生命・環境系）" name="Research Building"
@goto slide:20
@art tc

# slide 23
Correct! The ℓ1 norm is the sum of absolute values, 3 plus 4, which is 7. Welcome to the Graduate School building. The mean has a meaning: it is the value that minimizes the sum of squared deviations. So the mean filter is a least-squares estimate in each neighbourhood.
@at place="大学院自然科学研究棟" name="Graduate School of Science and Technology" room="Exhibit hall"
@hint "The entrance of the Graduate School of Science and Technology."
@art pj

# slide 24
The median is the value that minimizes the sum of absolute deviations, which we can show with the subdifferential. The median is robust to outliers, so for salt-and-pepper noise the median filter works much better than the mean filter.
@at room="Exhibit hall"
@art pbj

# slide 25
Filtering needs pixel values outside the image. So we first pad the outside, then filter. The simplest way is zero padding, which fills the outside with zeros.
@at room="Exhibit hall"

# slide 26
There are other ways to pad: circular padding repeats the image periodically, replica padding copies the boundary pixels, and symmetric padding mirrors the image. All of them are linear maps. In MATLAB, use padarray.
@at room="Exhibit hall"

# slide 27
Here we compare boundary processing with a large mean filter. Zero padding blurs the edges to black, and circular padding wraps values around from the opposite side. Replica and symmetric padding suppress both. Go through the door on the right to the last quiz room.
@at room="Exhibit hall"

# slide 28
This is the last quiz: which boundary processing fills the outside periodically with values from the opposite side? Choose an answer and go to its place.
@at room="Quiz room"
@quiz id=q4 q="Which boundary processing fills the outside periodically with values from the opposite side?" choices="Zero padding|Circular padding|Symmetric padding" answer=2
@branch on=q4 c1=slide:29 c2=slide:31 c3=slide:30
@art rcs

# slide 29
Not quite. Zero padding fills the outside with zeros, so the edges blur to black. No values wrap around. Go back to the quiz room of the Graduate School building and answer again.
@at place="悠久会館" name="Yukyu Kaikan"
@goto slide:28
@art pbi

# slide 30
Not quite. Symmetric padding mirrors the image at the boundary, so it uses the values just inside, not those from the opposite side. Go back to the quiz room of the Graduate School building and answer again.
@at place="学生会館" name="Student Hall"
@goto slide:28
@art pbt

# slide 31
Correct! Filling periodically with values from the opposite side is circular padding. You have reached MSIPLab. Here are the sample codes for checking today's topics in MATLAB: inner product and norm, moving average and Laplacian, gradient, order statistics, and boundary processing. Walk on to the slide on the right.
@at place="工学部　A棟" name="Engineering Building A" room="MSIPLab" side=east
@hint "The east entrance of Engineering Building A."
@art home

# slide 32
Finally, the exercise. Read moon.tif, find its ℓ1 norm, compute the Prewitt differences and the magnitude and direction of the gradient, and show them in colour. Well done! You have cleared lecture 3. You can visit our lab's website from the QR code on the wall behind you.
@at room="MSIPLab"
@qr msiplab url="https://www.eng.niigata-u.ac.jp/~msiplab/" label="Visit the lab website"
