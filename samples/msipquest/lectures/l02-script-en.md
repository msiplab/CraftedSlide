## entrance
Welcome to the building of lecture 2, Input and Output of Images. In this building, you learn pixel-wise processing. Just by applying the same transform to every pixel, you can change the brightness of an image and how its values are spread. We look at three things: the power-law transform, histogram equalization, and how to represent color. Walk to the right to see the slides in order.

## k1
The power-law transform raises a pixel value between 0 and 1 to the power of gamma. When gamma is less than 1, the image gets brighter; when it is greater than 1, darker. With 256 levels, a pixel of value 64 becomes 128 for gamma 0.5, and 16 for gamma 2.

## k2
Histogram equalization builds a lookup table automatically from the histogram. It uses the cumulative sum of the relative frequencies of the values, added up from the smallest value. No parameter like gamma is needed. The aim is to bring a distribution of values gathered in the dark range closer to a uniform distribution.

## k3
Seen along the gray axis, the RGB cube shows red, green and blue 120 degrees apart. The hue of HSV is this angle. Saturation is the purity of the color, and grows away from gray. Value is the largest of the three components. Hue is an angle, so 0 and 1 are the same red. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: in the power-law transform, what happens to the image when gamma is less than 1? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="Power-law transform: what happens when gamma is less than 1?" choices="Image gets darker|Becomes uniform|Image gets brighter" answer=3

## wrong1
Not quite. The image gets darker when gamma is greater than 1. When gamma is less than 1, the image gets brighter; for example, 64 becomes 128. Go back to the quiz room of the lecture 2 building and answer again.

## wrong2
Not quite. Bringing the distribution of values close to a uniform distribution is histogram equalization, which builds a lookup table from the cumulative sum. In the power-law transform, gamma less than 1 makes the image brighter. Go back to the quiz room of the lecture 2 building and answer again.

## correct
Correct! In the power-law transform, gamma less than 1 makes the image brighter.
