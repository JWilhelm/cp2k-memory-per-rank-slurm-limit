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

| Case | Slurm request | Memory granted per MPI rank (GB) | CP2K | Free memory per MPI rank printed by CP2K (GB) | Result | Folder |
|---|---|---|---|---|---|---|
| a: alone on an exclusive node (1.5 TB) | `--exclusive --mem=0` | whole node | current CP2K master | 98.2 | finished, G0W0+SOC gap 1.978 eV | [a_exclusive_node/master](runs/a_exclusive_node/master/) |
| a: alone on an exclusive node (1.5 TB) | `--exclusive --mem=0` | whole node | with the fix | 98.5 | finished, G0W0+SOC gap 1.978 eV | [a_exclusive_node/fix](runs/a_exclusive_node/fix/) |
| d: shared node, no memory option: Slurm grants 3802 MB per core, 243 GB | 64 cores, no `--mem` | 15.2 | current CP2K master | 43.1 | finished, G0W0+SOC gap 1.978 eV | [d_shared_node_no_mem_option/master](runs/d_shared_node_no_mem_option/master/) |
| d: shared node, no memory option: Slurm grants 3802 MB per core, 243 GB | 64 cores, no `--mem` | 15.2 | with the fix | 15.0 | finished, G0W0+SOC gap 1.978 eV | [d_shared_node_no_mem_option/fix](runs/d_shared_node_no_mem_option/fix/) |
| e: two job steps in one job, no memory option: Slurm grants each step 3802 MB per core, 243 GB | 2 x 64 cores, `srun --exact`, no `--mem` | 15.2 | current CP2K master | 42.8 | finished, G0W0+SOC gap 1.978 eV | [e_two_steps_no_memory_option/master/step_1](runs/e_two_steps_no_memory_option/master/step_1/) |
| e: two job steps in one job, no memory option: Slurm grants each step 3802 MB per core, 243 GB | 2 x 64 cores, `srun --exact`, no `--mem` | 15.2 | current CP2K master | 44.2 | finished, G0W0+SOC gap 1.978 eV | [e_two_steps_no_memory_option/master/step_2](runs/e_two_steps_no_memory_option/master/step_2/) |
| e: two job steps in one job, no memory option: Slurm grants each step 3802 MB per core, 243 GB | 2 x 64 cores, `srun --exact`, no `--mem` | 15.2 | with the fix | 15.0 | finished, G0W0+SOC gap 1.978 eV | [e_two_steps_no_memory_option/fix/step_1](runs/e_two_steps_no_memory_option/fix/step_1/) |
| e: two job steps in one job, no memory option: Slurm grants each step 3802 MB per core, 243 GB | 2 x 64 cores, `srun --exact`, no `--mem` | 15.2 | with the fix | 15.0 | finished, G0W0+SOC gap 1.978 eV | [e_two_steps_no_memory_option/fix/step_2](runs/e_two_steps_no_memory_option/fix/step_2/) |
| b: shared node, limit 160 GB | `--mem=160G` | 10.0 | current CP2K master | 41.3 | finished, G0W0+SOC gap 1.978 eV | [b_shared_node_mem_160G/master](runs/b_shared_node_mem_160G/master/) |
| b: shared node, limit 160 GB | `--mem=160G` | 10.0 | with the fix | 9.8 | finished, G0W0+SOC gap 1.978 eV | [b_shared_node_mem_160G/fix](runs/b_shared_node_mem_160G/fix/) |
| b: shared node, limit 64 GB | `--mem=64G` | 4.0 | current CP2K master | 43.6 | killed by Slurm (out of memory) | [b_shared_node_mem_64G/master](runs/b_shared_node_mem_64G/master/) |
| b: shared node, limit 64 GB | `--mem=64G` | 4.0 | with the fix | 3.4 | finished, G0W0+SOC gap 1.978 eV | [b_shared_node_mem_64G/fix](runs/b_shared_node_mem_64G/fix/) |
| b: shared node, limit 48 GB | `--mem=48G` | 3.0 | current CP2K master | 46.1 | killed by Slurm (out of memory) | [b_shared_node_mem_48G/master](runs/b_shared_node_mem_48G/master/) |
| b: shared node, limit 48 GB | `--mem=48G` | 3.0 | with the fix | 2.3 | finished, G0W0+SOC gap 1.978 eV | [b_shared_node_mem_48G/fix](runs/b_shared_node_mem_48G/fix/) |
| b: shared node, limit 24 GB | `--mem=24G` | 1.5 | current CP2K master | 46.1 | killed by Slurm (out of memory) | [b_shared_node_mem_24G/master](runs/b_shared_node_mem_24G/master/) |
| b: shared node, limit 24 GB | `--mem=24G` | 1.5 | with the fix | 0.7 | killed by Slurm (out of memory) | [b_shared_node_mem_24G/fix](runs/b_shared_node_mem_24G/fix/) |
| b: shared node, limit 16 GB | `--mem=16G` | 1.0 | current CP2K master | 46.0 | killed by Slurm (out of memory) | [b_shared_node_mem_16G/master](runs/b_shared_node_mem_16G/master/) |
| b: shared node, limit 16 GB | `--mem=16G` | 1.0 | with the fix | 0.2 | killed by Slurm (out of memory) | [b_shared_node_mem_16G/fix](runs/b_shared_node_mem_16G/fix/) |
| b: shared node, limit 8 GB | `--mem=8G` | 0.5 | current CP2K master | run ended before the line was printed | killed by Slurm (out of memory) | [b_shared_node_mem_8G/master](runs/b_shared_node_mem_8G/master/) |
| b: shared node, limit 8 GB | `--mem=8G` | 0.5 | with the fix | run ended before the line was printed | killed by Slurm (out of memory) | [b_shared_node_mem_8G/fix](runs/b_shared_node_mem_8G/fix/) |
| c: two job steps in one job, 64 GB each | `srun --exact --mem-per-cpu=1000M` | 4.0 | current CP2K master | 44.7 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_1000M/master/step_1](runs/c_two_steps_mem_per_cpu_1000M/master/step_1/) |
| c: two job steps in one job, 64 GB each | `srun --exact --mem-per-cpu=1000M` | 4.0 | current CP2K master | 46.2 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_1000M/master/step_2](runs/c_two_steps_mem_per_cpu_1000M/master/step_2/) |
| c: two job steps in one job, 64 GB each | `srun --exact --mem-per-cpu=1000M` | 4.0 | with the fix | 3.3 | finished, G0W0+SOC gap 1.978 eV | [c_two_steps_mem_per_cpu_1000M/fix/step_1](runs/c_two_steps_mem_per_cpu_1000M/fix/step_1/) |
| c: two job steps in one job, 64 GB each | `srun --exact --mem-per-cpu=1000M` | 4.0 | with the fix | 3.3 | finished, G0W0+SOC gap 1.978 eV | [c_two_steps_mem_per_cpu_1000M/fix/step_2](runs/c_two_steps_mem_per_cpu_1000M/fix/step_2/) |
| c: two job steps in one job, 48 GB each | `srun --exact --mem-per-cpu=750M` | 3.0 | current CP2K master | 44.0 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_750M/master/step_1](runs/c_two_steps_mem_per_cpu_750M/master/step_1/) |
| c: two job steps in one job, 48 GB each | `srun --exact --mem-per-cpu=750M` | 3.0 | current CP2K master | 45.5 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_750M/master/step_2](runs/c_two_steps_mem_per_cpu_750M/master/step_2/) |
| c: two job steps in one job, 48 GB each | `srun --exact --mem-per-cpu=750M` | 3.0 | with the fix | 2.2 | finished, G0W0+SOC gap 1.978 eV | [c_two_steps_mem_per_cpu_750M/fix/step_1](runs/c_two_steps_mem_per_cpu_750M/fix/step_1/) |
| c: two job steps in one job, 48 GB each | `srun --exact --mem-per-cpu=750M` | 3.0 | with the fix | 2.2 | finished, G0W0+SOC gap 1.978 eV | [c_two_steps_mem_per_cpu_750M/fix/step_2](runs/c_two_steps_mem_per_cpu_750M/fix/step_2/) |
| c: two job steps in one job, 24 GB each | `srun --exact --mem-per-cpu=375M` | 1.5 | current CP2K master | 47.2 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_375M/master/step_1](runs/c_two_steps_mem_per_cpu_375M/master/step_1/) |
| c: two job steps in one job, 24 GB each | `srun --exact --mem-per-cpu=375M` | 1.5 | current CP2K master | 46.5 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_375M/master/step_2](runs/c_two_steps_mem_per_cpu_375M/master/step_2/) |
| c: two job steps in one job, 24 GB each | `srun --exact --mem-per-cpu=375M` | 1.5 | with the fix | 0.7 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_375M/fix/step_1](runs/c_two_steps_mem_per_cpu_375M/fix/step_1/) |
| c: two job steps in one job, 24 GB each | `srun --exact --mem-per-cpu=375M` | 1.5 | with the fix | 0.7 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_375M/fix/step_2](runs/c_two_steps_mem_per_cpu_375M/fix/step_2/) |
| c: two job steps in one job, 16 GB each | `srun --exact --mem-per-cpu=250M` | 1.0 | current CP2K master | 46.9 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_250M/master/step_1](runs/c_two_steps_mem_per_cpu_250M/master/step_1/) |
| c: two job steps in one job, 16 GB each | `srun --exact --mem-per-cpu=250M` | 1.0 | current CP2K master | 46.2 | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_250M/master/step_2](runs/c_two_steps_mem_per_cpu_250M/master/step_2/) |
| c: two job steps in one job, 16 GB each | `srun --exact --mem-per-cpu=250M` | 1.0 | with the fix | run ended before the line was printed | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_250M/fix/step_1](runs/c_two_steps_mem_per_cpu_250M/fix/step_1/) |
| c: two job steps in one job, 16 GB each | `srun --exact --mem-per-cpu=250M` | 1.0 | with the fix | run ended before the line was printed | killed by Slurm (out of memory) | [c_two_steps_mem_per_cpu_250M/fix/step_2](runs/c_two_steps_mem_per_cpu_250M/fix/step_2/) |

## Files

- `runs/<case>/<master|fix>/`: `input.inp`, CP2K output `output.out`, `srun.log` (Slurm messages, exit code),
  `slurm_memory_limits.txt` (request, memory of the node, `memory.max` of every cgroup level of the job, and after the
  run the largest memory of the job, the number of out-of-memory kills and the state of every job step).
- `runs/login_quick/`: a small RI-RS GW regtest (H₂ chain, 2 MPI ranks) on a login node, where every user is limited
  to 300 GiB by a cgroup: the current CP2K master prints 178.7 GB per rank, the fix 160.4 GB, same band gap.
- `scripts/`: job scripts (`run_one_job.sbatch` for a and b, `run_two_steps.sbatch` for c), environment, and the
  scripts that print the Slurm limits.
- `make_table.py`: builds the table above from the run folders.
