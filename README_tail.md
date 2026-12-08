
## Files

- `runs/<case>/<master|fix>/`: `input.inp`, CP2K output `output.out`, `srun.log` (Slurm messages, exit code),
  `slurm_memory_limits.txt` (request, memory of the node, `memory.max` of every cgroup level of the job, and after the
  run the largest memory of the job, the number of out-of-memory kills and the state of every job step).
- `runs/login_quick/`: a small RI-RS GW regtest (H₂ chain, 2 MPI ranks) on a login node, where every user is limited
  to 300 GiB by a cgroup: the current CP2K master prints 178.7 GB per rank, the fix 160.4 GB, same band gap.
- `scripts/`: job scripts (`run_one_job.sbatch` for a and b, `run_two_steps.sbatch` for c), environment, and the
  scripts that print the Slurm limits.
- `make_table.py`: builds the table above from the run folders.
