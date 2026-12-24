## entrance
Welcome to the building of lecture 1, Digital Image Representation. A digital image is represented as an array of numbers. In this building, you learn to see an image as an array, how to compute the amount of data, and the range of pixel values. This is the basis of everything that follows. Walk to the right to see the slides in order.

## k1
An image can be represented as an array. A grayscale image is a two-dimensional array, and each element is called a pixel. A color image adds a color axis and becomes three-dimensional, and a color video adds a time axis and becomes four-dimensional. In a color image, the set of color components at one position is called a pixel. In volume data, an element is called a voxel.

## k2
The amount of data of an image is the number of bits per element times the number of elements. A 2304×3456 grayscale image with 8 bits per element takes about 8 megabytes. A color image of the same size in double precision, 64 bits per element, takes about 191 megabytes, 24 times as much.

## k3
A pixel value is an integer in a range set by the number of bits. With 8 bits, there are 2 to the power of 8, or 256 levels, from 0 to 255. The largest value is 255, but 0 is included, so a pixel can take 256 values. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: how many values can one pixel of an 8-bit grayscale image take? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="How many values can an 8-bit pixel take?" choices="256 values|255 values|8 values" answer=1

## wrong2
Not quite. 255 is the largest value. The values from 0 to 255 include 0, so there are 256 values. Go back to the quiz room of the lecture 1 building and answer again.

## wrong3
Not quite. 8 is the number of bits. 8 bits can represent 2 to the power of 8, or 256 values. Go back to the quiz room of the lecture 1 building and answer again.

## correct
Correct! An 8-bit pixel takes 256 values, from 0 to 255.
