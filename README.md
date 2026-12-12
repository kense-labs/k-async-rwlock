# k-async-rwlock

K0150 · 读写锁 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

异步读写锁，支持 1–64 个并发读者，写者独占全部许可，入口串行化许可获取。等待和立即尝试均可用，取消时返还已持许可。排空任务后由所有者关闭。未保证公平、线程间关闭竞争、升级或重入。

## 使用与验证

在消费项目运行 `k add kense-labs/k-async-rwlock` 和 `k lock`，然后在源码中使用 `import async_rwlock;`。

[实现](async_rwlock.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

容量 1–8，枚举每种已占用数、读写模式及入口是否被占用，独立核对许可可用性、工作结果和资源归还。端到端另核对两个读者实际重叠、写者不重叠、取得部分许可后超时取消和随后成功写入。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
