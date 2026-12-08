#!/bin/bash
# Two RI-RS GW runs of input.inp at the same time in one job (farming), each as its own
# job step with its own memory: srun --exact --mem-per-cpu, in the folders step_1 and step_2.
# sbatch --mem-per-cpu=<limit per core> ... run_two_steps.sbatch <build>
#SBATCH -N 1
#SBATCH --ntasks=32
#SBATCH --cpus-per-task=4
O=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/54_Claude/cp2k_cgroup_memory_20261207
source $O/runs/environment.sh $1
bash $O/runs/print_slurm_memory_limits.sh > slurm_memory_limits.txt 2>&1
for step in step_1 step_2; do
  (cd $step && srun --exact -n 16 -c 4 --mem-per-cpu=${SLURM_MEM_PER_CPU}M --cpu-bind=cores $CP2K -i input.inp -o output.out > srun.log 2>&1; echo "srun exit code $?" >> srun.log) &
done
wait
bash $O/runs/print_slurm_memory_peak.sh >> slurm_memory_limits.txt 2>&1
