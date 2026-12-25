## entrance
Welcome to the building of lecture 13, Dictionary Learning. So far, we fixed a dictionary first and then found the coefficients. In this last lecture, we learn the dictionary itself, together with the coefficients, from example images. In this building, you learn the KLT, k-SVD, and convolutional dictionaries. Walk to the right to see the slides in order.

## k1
The KLT, that is, principal component analysis, is the optimal orthogonal dictionary for the data. The data are centered first, by subtracting the mean. The KLT is then found by the eigendecomposition of the covariance matrix of the data, arranging the eigenvectors in decreasing order of eigenvalue. As in the figure, the direction in which the data spread most becomes the first basis vector. A few basis vectors can approximate the data.

## k2
k-SVD learns the dictionary and the coefficients together, with at most K nonzero coefficients. It alternates two steps: the sparse approximation step, which fixes the dictionary and finds the coefficients, and the dictionary update step, which fixes the atoms one by one with the SVD.

## k3
Convolutional dictionary learning learns a synthesis filter bank, that is, a convolutional synthesis dictionary. Unlike a block-wise dictionary, the filters can straddle the block borders, which overcomes the discontinuities at block boundaries. The filters are placed with a stride equal to the block width. It also alternates the sparse approximation step and the dictionary update step. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: in k-SVD, which step alternates with the sparse approximation step? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="In k-SVD, which step alternates with sparse approximation?" choices="Dictionary update|Eigendecomposition|Soft thresholding" answer=1

## wrong2
Not quite. Eigendecomposition is how the dictionary of the KLT, that is, principal component analysis, is found. k-SVD alternates the sparse approximation step and the dictionary update step. Go back to the quiz room of the lecture 13 building and answer again.

## wrong3
Not quite. Soft thresholding is the operation used to find the coefficients in ISTA. k-SVD alternates the sparse approximation step and the dictionary update step, which fixes the atoms one by one. Go back to the quiz room of the lecture 13 building and answer again.

## correct
Correct! k-SVD alternates the sparse approximation step and the dictionary update step.
