# 有限域契约验证

- 实现提交 `2e351cebc821d7fabec38af50feace01f2c73dca`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为异步读写锁，支持 1–64 个并发读者，写者独占全部许可，入口串行化许可获取。等待和立即尝试均可用，取消时返还已持许可。排空任务后由所有者关闭。未保证公平、线程间关闭竞争、升级或重入。
- [独立判据及枚举](model.k) 生成 176 个观察值，期望为真的有 44 个，为假的有 132 个。
- 输入边界为容量 1–8，枚举每种已占用数、读写模式及入口是否被占用，独立核对许可可用性、工作结果和资源归还。端到端另核对两个读者实际重叠、写者不重叠、取得部分许可后超时取消和随后成功写入。
- 契约文件 SHA-256 为 `8f46d9ceb11f7362e4f111823a6b295fe860ff8fa6c954a93ec634192549d5f1`。

## 结果

```text
states: 351 generated, 176 distinct, 0 left on queue, depth 2
actions (times enabled): Done=175 Evaluate=175
VERDICT: PASS
states: 353 generated, 177 distinct, 0 left on queue, depth 2
actions (times enabled): Done=176 Evaluate=176
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if write { lock.capacity }` 改为 `if write { 1 }` 后，第 14 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
