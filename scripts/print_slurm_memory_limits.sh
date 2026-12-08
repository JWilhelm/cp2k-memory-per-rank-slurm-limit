# What Slurm grants the job: request, memory of the node, and the memory limit of every
# cgroup level of the job (memory.max; "max" = no limit).
scontrol show job $SLURM_JOB_ID | grep -E "JobId|NumNodes|TRES|MinMemory|OverSubscribe"
env | grep -E "^SLURM_MEM|^SLURM_CPUS_ON_NODE|^SLURM_NTASKS=" | sort
grep -E "MemTotal|MemAvailable" /proc/meminfo
path=$(sed -n 's/^0:://p' /proc/self/cgroup)
while [ -n "$path" ]; do
  [ -f /sys/fs/cgroup$path/memory.max ] && echo "$path memory.max $(cat /sys/fs/cgroup$path/memory.max) memory.current $(cat /sys/fs/cgroup$path/memory.current)"
  path=${path%/*}
done
