import std;
import async_rwlock from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import channel;
async fn value() -> i64 { return 42; }
async fn main() {
    var k = 0; for cap in 1..9 { for held in cap + 1 { for write in 2 { for blocked in 2 {
        var l = async_rwlock::open_lock(cap); let permits = channel::Channel<i64> { id: l.permits }; let gate = channel::Channel<i64> { id: l.gate };
        for j in held { let x, rc = channel::try_recv(permits); assert(rc == 1); }
        if blocked == 1 { let x, rc = channel::try_recv(gate); assert(rc == 1); }
        let r = await async_rwlock::run_guard(l, value(), write == 1, false);
        let want = blocked == 0 && (if write == 1 { held == 0 } else { held < cap });
        var ok = channel::len(permits) == cap - held && channel::len(gate) == 1 - blocked && (if want { r.value == 42 } else { r.status == 2 });
        for j in held { channel::try_send(permits, 1); } if blocked == 1 { channel::try_send(gate, 1); }
        let closed = async_rwlock::close_lock(l); law(k, want, r.status == 0, ok && closed); k += 1;
    } } } }
}
