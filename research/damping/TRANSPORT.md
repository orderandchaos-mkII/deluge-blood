# Separate test of velocity transport

[Section 3.2.2 of Sato et al.](https://pub.ista.ac.at/group_wojtan/projects/2018_Sato_XNBFLIP/XNBFLIP.pdf#page=5) motivates this follow-up. The idea is to treat a marker as a sample of a velocity field when a numerical correction displaces it. The published method uses pairwise separation in a narrow band. This test borrows only the first-order velocity update. Deluge still computes the shift from cell volume.

This question arose during the literature review. The first diagnostic trials were already running. We wrote this protocol before testing velocity transport. The cases overlap the main panel. They do not constitute an independent validation set.

## Intervention

For each position rule, run one additional simulation with no fitted coefficient. Evaluate the gradient of each projected MAC velocity component at the departure position using the release APIC stencil, including its handling of missing air faces. Compute the realized displacement between the normal move and a second move with the defect field set to zero. Both moves include the same timestep, trial velocities, limits and collisions.

Add the product of the grid Jacobian and this displacement to the stored particle velocity after movement. The derivative in the library is per cell. Divide the displacement in metres by the grid spacing. If the two moves yield different velocities before the update, skip that particle to avoid overriding contact and count the skip. Keep the same treatment in both APIC and filtered FLIP. Leave particle weights, positions, pressure solve and APIC gradients unchanged during this extra update. Report cumulative change in translational kinetic energy caused by the update alone, the maximum velocity increment in units of $A\omega$, and the number of skips.

## Comparison

Use the 24 scan cases at nominal $A/h=0.48$ and $0.72$ and the eight corresponding regular cases. Run both defects with and without velocity transport. This requires 64 extra trajectories of 40 periods. On the main scan compare paired changes in absolute amplitude and phase errors against the fine gravity reference and peak speed across the shot. Keep per-transfer results, the two heights and the lattice separate. Check how much of the current-minus-prior gap remains after enabling transport on both sides. Do not select a parameter or a solver default from this test.

The comparison asks whether this specific resampling idea helps. It cannot validate or reject the full narrow-band algorithm. Even an exact first-order remap of a linear field need not conserve total momentum, particularly with nonuniform particle sampling. Compensating every particle does not imply that kinetic energy or a particular mode is conserved.
