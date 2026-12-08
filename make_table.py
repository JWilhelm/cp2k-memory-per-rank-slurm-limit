#!/usr/bin/env python3
"""Table of all test cases from the run folders (README.md is README_head.md + this table)."""
import glob, os, re

CASES = [
    ("a_exclusive_node", "a", "alone on an exclusive node (1.5 TB)", "`--exclusive --mem=0`"),
    ("d_shared_node_no_mem_option", "d", "shared node, no memory option: Slurm grants 3802 MB per core, 243 GB", "64 cores, no `--mem`"),
    ("e_two_steps_no_memory_option", "e", "two job steps in one job, no memory option: Slurm grants each step 3802 MB per core, 243 GB", "2 x 64 cores, `srun --exact`, no `--mem`"),
    ("b_shared_node_mem_160G", "b", "shared node, limit 160 GB", "`--mem=160G`"),
    ("b_shared_node_mem_64G", "b", "shared node, limit 64 GB", "`--mem=64G`"),
    ("b_shared_node_mem_48G", "b", "shared node, limit 48 GB", "`--mem=48G`"),
    ("b_shared_node_mem_24G", "b", "shared node, limit 24 GB", "`--mem=24G`"),
    ("b_shared_node_mem_16G", "b", "shared node, limit 16 GB", "`--mem=16G`"),
    ("b_shared_node_mem_8G", "b", "shared node, limit 8 GB", "`--mem=8G`"),
    ("c_two_steps_mem_per_cpu_1000M", "c", "two job steps in one job, 64 GB each", "`srun --exact --mem-per-cpu=1000M`"),
    ("c_two_steps_mem_per_cpu_750M", "c", "two job steps in one job, 48 GB each", "`srun --exact --mem-per-cpu=750M`"),
    ("c_two_steps_mem_per_cpu_375M", "c", "two job steps in one job, 24 GB each", "`srun --exact --mem-per-cpu=375M`"),
    ("c_two_steps_mem_per_cpu_250M", "c", "two job steps in one job, 16 GB each", "`srun --exact --mem-per-cpu=250M`"),
]
LIMIT_GB = {"160G": 160, "64G": 64, "48G": 48, "24G": 24, "16G": 16, "8G": 8, "1000M": 64, "750M": 48, "375M": 24, "250M": 16}
BUILD = {"master": "current CP2K master", "fix": "with the fix"}


def read(path):
    return open(path, errors="replace").read() if os.path.exists(path) else ""


rows = []
for folder, case, text, request in CASES:
    key = folder.split("_")[-1]
    limit = 243.3 if folder[:2] in ("d_", "e_") else LIMIT_GB.get(key)
    for build in ("master", "fix"):
        base = f"runs/{folder}/{build}"
        steps = sorted(glob.glob(base + "/step_*")) or [base]
        for step in steps:
            out = read(step + "/output.out")
            log = read(step + "/srun.log")
            if not os.path.isdir(step):
                continue
            if not out and not log:
                rows.append((case, text, request, limit, BUILD[build], None, "not run yet (job waits in the queue)", step))
                continue
            avail = re.findall(r"^ Available memory per MPI process\s+([\d.]+) GB", out, re.M)
            gap = re.search(r"G0W0\+SOC direct band gap \(eV\):\s+([\d.]+)", out)
            if "PROGRAM ENDED" in out and gap:
                result = f"finished, G0W0+SOC gap {gap.group(1)} eV"
            elif "oom_kill" in log or "Out Of Memory" in log:
                result = "killed by Slurm (out of memory)"
            else:
                result = "failed"
            rows.append((case, text, request, limit, BUILD[build], avail[0] if avail else None, result, step))

lines = ["| Case | Slurm request | Memory granted per MPI rank (GB) | CP2K | Free memory per MPI rank printed by CP2K (GB) | Result | Folder |",
         "|---|---|---|---|---|---|---|"]
for case, text, request, limit, build, avail, result, step in rows:
    granted = "whole node" if case == "a" else "see folder" if limit is None else f"{limit / 16:.1f}"
    printed = avail if avail else "run ended before the line was printed"
    if "not run" in result:
        printed = "-"
    lines.append(f"| {case}: {text} | {request} | {granted} | {build} | {printed} | {result} | [{step[5:]}]({step}/) |")
open("table.md", "w").write("\n".join(lines) + "\n")
open("README.md", "w").write(open("README_head.md").read() + "\n" + "\n".join(lines) + "\n" + open("README_tail.md").read())
print("\n".join(lines))
