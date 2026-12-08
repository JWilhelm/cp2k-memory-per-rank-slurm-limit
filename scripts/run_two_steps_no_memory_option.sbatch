#!/bin/bash
# Farming as most users do it: two RI-RS GW runs of input.inp at the same time in one job,
# each as its own job step (srun --exact), no memory option anywhere.
# sbatch ... run_two_steps_no_memory_option.sbatch <build>
#SBATCH -N 1
#SBATCH --ntasks=32
#SBATCH --cpus-per-task=4
O=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/54_Claude/cp2k_cgroup_memory_20261207
source $O/runs/environment.sh $1
bash $O/runs/print_slurm_memory_limits.sh > slurm_memory_limits.txt 2>&1
for step in step_1 step_2; do
  (cd $step && srun --exact -n 1 -c 4 bash $O/runs/print_step_cgroup.sh > step_cgroup.txt 2>&1; srun --exact -n 16 -c 4 --cpu-bind=cores $CP2K -i input.inp -o output.out > srun.log 2>&1; echo "srun exit code $?" >> srun.log) &
done
wait
bash $O/runs/print_slurm_memory_peak.sh >> slurm_memory_limits.txt 2>&1
