# cgroup levels of a job step: memory limit, memory in use and cores (cpuset) of every level
path=$(sed -n 's/^0:://p' /proc/self/cgroup)
while [ -n "$path" ]; do
  d=/sys/fs/cgroup$path
  echo "$path memory.max $(cat $d/memory.max 2>/dev/null) memory.current $(cat $d/memory.current 2>/dev/null) cpuset.cpus.effective $(cat $d/cpuset.cpus.effective 2>/dev/null)"
  path=${path%/*}
done
echo "root cpuset.cpus.effective $(cat /sys/fs/cgroup/cpuset.cpus.effective)"
