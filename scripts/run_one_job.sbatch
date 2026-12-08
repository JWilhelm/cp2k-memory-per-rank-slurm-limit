#!/bin/bash
# One RI-RS GW run (16 MPI ranks x 4 OpenMP threads) of input.inp in the submit folder.
# Exclusive node:       sbatch --exclusive --mem=0 ... run_one_job.sbatch <build>
# Shared node, limit:   sbatch --mem=<limit> ...       run_one_job.sbatch <build>
#SBATCH -N 1
#SBATCH --ntasks=16
#SBATCH --cpus-per-task=4
O=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/54_Claude/cp2k_cgroup_memory_20261207
source $O/runs/environment.sh $1
bash $O/runs/print_slurm_memory_limits.sh > slurm_memory_limits.txt 2>&1
srun -n 16 -c 4 --cpu-bind=cores $CP2K -i input.inp -o output.out > srun.log 2>&1
echo "srun exit code $?" >> srun.log
bash $O/runs/print_slurm_memory_peak.sh >> slurm_memory_limits.txt 2>&1
