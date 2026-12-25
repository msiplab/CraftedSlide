## entrance
Welcome to the building of lecture 5, Fourier Analysis. Fourier analysis looks at an image as a combination of sinusoids of various directions and frequencies. In this building, you learn how to split a signal into sinusoids, that convolution becomes multiplication per frequency, and that waves in images have a direction and a fineness. Walk to the right to see the slides in order.

## k1
A signal can be split into a superposition of sinusoids. Adding a slow wave and a fast wave makes one signal. The distribution of how much of each frequency a signal contains is called the frequency spectrum. The frequency spectrum can be viewed as the amplitude spectrum, the size of each wave, and the phase spectrum, the shift of each wave.

## k2
The Fourier transform of the impulse response is called the frequency response. Convolution in the spatiotemporal domain becomes, in the frequency domain, the product of the frequency response and the input spectrum. In other words, a filter boosts or attenuates each frequency. In the figure, the higher the frequency, the more it is attenuated.

## k3
Waves in images have not only a frequency but also a direction. A wave oscillates along its angular frequency vector, and its stripes are perpendicular to that direction. The longer the angular frequency vector, the finer the stripes. Go through the door on the right to the quiz room.

## quiz
Welcome to the quiz room. Here is a quiz: what does convolution in the spatiotemporal domain become in the frequency domain? Each answer gives you a hint to a different place. Go there to find out whether you were right.
@quiz q="What does convolution in the spatiotemporal domain become in the frequency domain?" choices="Sum of spectra|Product of spectra|Shuffled frequencies" answer=2

## wrong1
Not quite. A sum of spectra comes from adding two signals. Convolution becomes, in the frequency domain, the product of the frequency response and the input spectrum. Go back to the quiz room of the lecture 5 building and answer again.

## wrong3
Not quite. Convolution does not reorder the frequencies. Each frequency stays in place, and its size changes by the frequency response it is multiplied by. Go back to the quiz room of the lecture 5 building and answer again.

## correct
Correct! Convolution in the spatiotemporal domain becomes, in the frequency domain, the product of the frequency response and the input spectrum.
