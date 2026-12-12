import std;
import async_rwlock from "..";
import channel;
import tasks;
import os;
async fn tagged(log: channel::Channel<i64>, id: i64) -> i64 {
    channel::try_send(log, id); let _ = await delay_ms(10); channel::try_send(log, -id); return id;
}
async fn main() {
    var l = async_rwlock::open_lock(2); let log = channel::open<i64>(10);
    let a, b, c = await tasks::join3(async_rwlock::read_guard(l, tagged(log, 1)), async_rwlock::read_guard(l, tagged(log, 2)), async_rwlock::write_guard(l, tagged(log, 3)));
    assert(a.value == 1 && b.value == 2 && c.value == 3);
    var readers = 0; var overlap = false; var writer = false;
    for i in 6 { let x, r = channel::try_recv(log); assert(r == 1);
        if x == 3 { assert(readers == 0); writer = true; } else if x == -3 { assert(writer); writer = false; }
        else { assert(!writer); readers += if x > 0 { 1 } else { -1 }; if readers == 2 { overlap = true; } }
    }
    assert(overlap && readers == 0 && !writer);
    let permits = channel::Channel<i64> { id: l.permits }; let p, rc = channel::try_recv(permits); assert(rc == 1);
    let ignored, done = await tasks::timeout(async_rwlock::write_guard(l, tagged(log, 4)), 3);
    assert(!done && channel::len(permits) == 1 && channel::len(log) == 0 && !async_rwlock::close_lock(l));
    channel::try_send(permits, p);
    let replay = await async_rwlock::write_guard(l, tagged(log, 5), false); assert(replay.value == 5 && async_rwlock::close_lock(l));
    assert(async_rwlock::rwlock_diagnostic(2) == "busy"); channel::close(log); channel::release(log); print("E2E OK");
}
