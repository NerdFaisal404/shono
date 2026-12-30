//! Keeps recognition on the performance cores: a step waits for its slowest thread, so little cores only hold it back.

/// Moves the calling thread to the fast cores and returns how many threads to use.
#[cfg(any(target_os = "android", target_os = "linux"))]
pub fn claim_fast_cores() -> usize {
    let capacity = |cpu| -> Option<u32> {
        let path = format!("/sys/devices/system/cpu/cpu{cpu}/cpu_capacity");
        std::fs::read_to_string(path).ok()?.trim().parse().ok()
    };
    let capacities: Vec<u32> = (0..).map_while(capacity).collect();
    let Some(max) = capacities.iter().max() else { return 1 };
    let fast = || (0..capacities.len()).filter(|&cpu| capacities[cpu] * 10 >= max * 9);

    // SAFETY: cpu_set_t is a plain bit set, and pid 0 is the calling thread.
    unsafe {
        let mut set: libc::cpu_set_t = std::mem::zeroed();
        fast().for_each(|cpu| libc::CPU_SET(cpu, &mut set));
        libc::sched_setaffinity(0, size_of_val(&set), &set);
    }
    fast().count().min(4)
}

#[cfg(target_vendor = "apple")]
pub fn claim_fast_cores() -> usize {
    let mut cores: libc::c_int = 0;
    let mut size = size_of_val(&cores);
    // SAFETY: the sysctl writes one int. High QoS is what puts a thread on the performance cores.
    unsafe {
        libc::pthread_set_qos_class_self_np(libc::qos_class_t::QOS_CLASS_USER_INITIATED, 0);
        let name = c"hw.perflevel0.physicalcpu".as_ptr();
        libc::sysctlbyname(name, (&raw mut cores).cast(), &mut size, std::ptr::null_mut(), 0);
    }
    cores.clamp(1, 4) as usize
}

#[cfg(not(any(target_os = "android", target_os = "linux", target_vendor = "apple")))]
pub fn claim_fast_cores() -> usize {
    std::thread::available_parallelism().map_or(1, |n| (n.get() / 2).clamp(1, 4))
}
