# Do the two wave measurements refer to the same instant?

A follow-up on the saved signals, after the original decisions and clock control. For particle positions y and corresponding stored velocities v, write

$$
H = \frac{2D}{A}\langle\cos(ky)\rangle-H_0,\qquad
V = -\frac{2Dk}{A\omega}\langle v\sin(ky)\rangle,\qquad \theta=\omega t.
$$

If v is exactly dy/dt, the chain rule gives dH/dθ = V independently of the equations of motion. Numerical repositioning and reading velocity before the final particle move can break this identity. Apply it to the portions that reverse with the initial launch. Remove the reference sine and cosine before differencing, so a reference signal produces zero discrepancy exactly. Use a centred fourth-order derivative on the middle 56 samples. Use both one and two sample intervals for the stencil. These give a median RMS discrepancy of 0.606% with the release and 0.029% and 0.056% with the candidate. This is internal consistency. An incorrect wave can still have consistent derivatives.

For the release the position update uses velocity already affected by this step's projection. If a velocity represents an interval average, the end-of-step observation labels it half a solver step too late. Test this explanation without modifying either solver. Interpolate the measured velocity forward by half a **solver** interval, using a cubic through the surrounding four **observation** times. Include the opposite shift as a control. Use a centred stencil mirrored for the opposite shift. In samples the offset is ±32 divided by the number of solver steps per period. Compare the shifted velocity at the nominal height times with both the measured slope and linear theory. Apply these same shifts to both methods. No fitting or selection of the better shift by case.

Use the same 56 observations, with no extrapolation. If timing explains much of the difference, the forward shift should reduce the release discrepancy more than the opposite shift. Report either outcome, including what happened against the physical reference. Comparisons are diagnostic. They cannot recover unobserved fast motion or change the wave decisions.
