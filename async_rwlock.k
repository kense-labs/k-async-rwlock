namespace async_rwlock;
import std;
import channel;
struct Lock { gate: u64 = 0, permits: u64 = 0, capacity: i64 = 0 }
struct Result { status: i64 = 1, value: i64 = 0 }
fn rwlock_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 2 { return "busy"; } return "closed or invalid capacity"; }
fn open_lock(capacity: i64) -> Lock {
    if capacity < 1 || capacity > 64 { return Lock { .. }; }
    let gate = channel::open<i64>(1); let permits = channel::open<i64>(capacity);
    if gate.id == 0 || permits.id == 0 { channel::release(gate); channel::release(permits); return Lock { .. }; }
    channel::try_send(gate, 1); for i in capacity { channel::try_send(permits, 1); }
    return Lock { gate: gate.id, permits: permits.id, capacity: capacity };
}
async fn acquire(ch: channel::Channel<i64>, wait: bool) -> bool {
    if wait { let n, ok = await channel::recv_async(ch); return ok; }
    let n, rc = channel::try_recv(ch); return rc == 1;
}
// A single gate serializes acquisition, including a writer gathering all permits.
async fn run_guard(lock: Lock, body: task<i64>, write: bool, wait: bool) -> Result {
    if lock.gate == 0 { body.cancel(); return Result { .. }; }
    let gate = channel::Channel<i64> { id: lock.gate }; let permits = channel::Channel<i64> { id: lock.permits };
    let entered = await acquire(gate, wait); if !entered { body.cancel(); return Result { status: 2, .. }; }
    var holding = true; var n = 0;
    defer { for i in n { channel::try_send(permits, 1); } if holding { channel::try_send(gate, 1); } }
    let required = if write { lock.capacity } else { 1 };
    while n < required {
        let ok = await acquire(permits, wait); if !ok { body.cancel(); return Result { status: 2, .. }; } n += 1;
    }
    channel::try_send(gate, 1); holding = false;
    let value = await body; return Result { status: 0, value: value };
}
fn read_guard(lock: Lock, body: task<i64>, wait: bool = true) -> task<Result> { return run_guard(lock, body, false, wait); }
fn write_guard(lock: Lock, body: task<i64>, wait: bool = true) -> task<Result> { return run_guard(lock, body, true, wait); }
fn close_lock(lock: Lock&) -> bool {
    if lock.gate == 0 { return false; }
    let gate = channel::Channel<i64> { id: lock.gate }; let permits = channel::Channel<i64> { id: lock.permits };
    if channel::len(gate) != 1 || channel::len(permits) != lock.capacity { return false; }
    channel::close(gate); channel::close(permits); channel::release(gate); channel::release(permits); lock.gate = 0; lock.permits = 0; return true;
}
