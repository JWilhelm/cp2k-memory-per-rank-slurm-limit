# After the run: largest memory the job occupied and whether the kernel killed a process of the
# job for exceeding the limit (oom_kill > 0), from the cgroup of the job; state of every job step.
job=$(sed -n 's/^0:://p' /proc/self/cgroup | sed 's|\(job_[0-9]*\).*|\1|')
echo "job memory.peak $(cat /sys/fs/cgroup$job/memory.peak) bytes"
grep -E "^oom_kill " /sys/fs/cgroup$job/memory.events
sleep 15
sacct -j $SLURM_JOB_ID -n -o JobID%20,State%16,ExitCode,MaxRSS,Elapsed
