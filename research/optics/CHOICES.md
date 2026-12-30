# Settings to check on the remaining frames

The calibration used frames 0, 2 and 4 from both shots at 240 × 150. See the [plan](PLAN.md), [settings](shoot/tuning.blood) and [scores](results/development.tsv). These choices were made after inspecting the calibration images, before scoring 1, 3 and 5. We used the original render for the references.

* Fast uses f-2. Two samples, a single spatial pass at 2.25 and Standard reconstruction, illumination and transport. Reusing a prepared Standard view matters when adjusting the camera. Reducing density to 1.5 samples per cell was quicker on the small images but introduced visible changes in the rim. Keeping two samples per cell lets the camera and sample count change independently.
* Detail uses d-6. Start with Final, increase the maximum from 24 to 64 rays, raise the minimum from eight to sixteen, use a linear noise threshold of 0.006 and filter once at 0.85. It had the smallest average display error on both development shots among these candidates. Budget extra time to sample reflections.
* Also check d-8 as a recipe on Final. Keep the same sample decisions. Reduce the filter to one pass and its sigma to 1.4. This costs no extra rays. It may leave more noise in other shots.

Use the same three comparative criteria from the plan on the remaining frames. Retain every preset irrespective of ranking. Report results on the two 240 × 150 sequences and repeat at 640 × 400 to check the effect of viewing scale. Show neighbouring-frame changes using the complete sequences and fixed cameras. Use the 640 × 400 size for timings. Timing is descriptive and tied to hardware. Keep an additional set of higher-resolution examples for visual inspection.
