# OnePlus 15 · Android 16 · 6.12.23 · KMI 5

仅用于 [OnePlusOSS common d9053b9](https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8850/tree/d9053b907db4bb5da938e9cf947d0ae32302ceaf)。此版本的原厂配置关闭以下三项。工作流在内核配置前校验并应用对应补丁，任意补丁不匹配即停止。

| 选项 | 补丁 | 兼容处理 |
| --- | --- | --- |
| CGROUP_PIDS | fix_cgroup_limits_kabi_6.12.23.patch | 保留原有子系统编号和数组大小，单独存储 PIDS 状态 |
| NF_TABLES 或 BRIDGE_NETFILTER | netfilter-netns-kmi.patch | 使用 netns_nf 预留槽保存指针，由 pernet 分配和释放额外状态，保留 struct net 原有布局 |
| BRIDGE_NETFILTER | bridge-skb-kmi.patch | 保留已有 skb 扩展编号和结构布局 |

PIDS 补丁原样取自 [Goldzxcbug/Droidspaces_Kernel_patch @ dc0f76b](https://github.com/Goldzxcbug/Droidspaces_Kernel_patch/blob/dc0f76bedd790b7738e5695509297ee71ca4a2c2/cgroup_limits/fix_cgroup_limits_kabi_6.12.23.patch)，附带上游 [MIT 许可证](LICENSE)。SHA-256 为 7054531dc6902a51346ca3877d7408c4f94d06274f7c218a1f08badabeb6abe8。

两份网络补丁是本仓库针对该版本单独编写的实验性改动，保留模块版本校验。镜像配置检查无法判断能否开机。保留可恢复的原厂 boot，启动后还需检查原厂模块、Wi-Fi、热点及容器网络和进程限制。
