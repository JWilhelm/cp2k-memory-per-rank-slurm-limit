# CP2K build ($1 = master or fix) and its libraries on Otus (PC2 Paderborn)
O=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/54_Claude/cp2k_cgroup_memory_20261207
module load chem CP2K/2026.2-foss-2025b-cpu >/dev/null 2>&1
export LD_LIBRARY_PATH=$O/runtime_$1:/scratch/hpc-prf-metdyn/eprop2d1_Jan/54_Claude/gw_p43_rpa_rirs_small_cell_full_kp/0000_build_otus_forces/libint_install/lib:$LD_LIBRARY_PATH
export CP2K=$O/runtime_$1/cp2k.psmp
export CP2K_DATA_DIR=$O/source/data
export OMP_NUM_THREADS=4 OPENBLAS_NUM_THREADS=1 OMP_PLACES=cores OMP_PROC_BIND=close OMP_STACKSIZE=256M
