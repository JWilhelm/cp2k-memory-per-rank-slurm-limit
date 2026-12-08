# CP2K: free memory per MPI rank on a node shared with other jobs

Test calculations for a CP2K pull request. Low-scaling GW and RPA with real-space fitting (RI-RS) size their work
arrays from the free memory per MPI rank. CP2K took this number from the free memory of the whole node
(`MemAvailable` in `/proc/meminfo`) divided by the MPI ranks of the run on that node. On a node shared with other
jobs, Slurm grants a job only part of the node's memory and enforces it as the memory limit of a control group
(cgroup). CP2K did not see this limit, planned with far more memory than the job may use, and was killed by Slurm.
With the fix, the free memory per rank is the smaller of the node figure and the memory left below the cgroup limit
of the job (or job step), divided by the ranks that share this limit.

## Calculation

- G0W0@PBE+SOC band gap of a WSe₂ monolayer, RI-RS GW with k-points, 16x16x1 k-mesh, basis set
  aug-TZVP-MOLOPT-GTH-tier-2 (input: [`scripts/input.inp`](scripts/input.inp), same input in every run).
- 16 MPI ranks x 4 OpenMP threads (64 cores) per run.
- Machine: Otus at PC2 Paderborn, nodes with 192 cores and 730 GB memory, Slurm 25.11 with cgroup v2.
- "current CP2K master" = commit `8d30802d5e`; "with the fix" = the same commit plus [`fix.patch`](fix.patch).

## Test cases

The set was fixed as three ways of running the same input, and several memory limits for the shared cases:

- **a**: one job alone on an exclusive node (`sbatch --exclusive --mem=0`).
- **b**: one job on a node shared with other jobs, with a Slurm memory limit (`sbatch --mem=...`, not exclusive):
  160, 64, 48, 24, 16 and 8 GB, i.e. 10 to 0.5 GB per MPI rank.
- **c**: two runs at the same time in one job, each as its own job step with its own memory
  (`srun --exact --mem-per-cpu=...`): 64, 48, 24 and 16 GB per step.

Every case is run with the current CP2K master and with the fix; all runs are listed, also the ones that fail with
both builds. The run needs about 31 GB (48 GB limit) to 43 GB (64 GB limit) when it knows the limit; with 24 GB or
less it cannot finish with either build, and with the fix CP2K says so in the output
("estimated memory exceeds the available memory") before Slurm ends the run.

"Free memory per MPI rank printed by CP2K" is the first line `Available memory per MPI process` of the output
(after the distribution of D), the number the RI-RS routines plan with. "Memory granted per MPI rank" is the Slurm
limit divided by the 16 ranks; part of it is already occupied when the line is printed.

## Table of all test cases
