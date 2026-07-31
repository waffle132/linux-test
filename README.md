Linux 系统资源监控脚本 

一个轻量级的 Linux 系统资源监控脚本，支持对**内存**、**CPU** 和**磁盘**进行实时采样，当使用率超过阈值时通过**钉钉机器人**发送告警通知，并记录本地日志。

功能特性

- **内存监控** —  `free -m` 计算内存使用百分比
- **CPU 监控** — 读取 `/proc/stat` 两次采样计算瞬时 CPU 使用率
- **磁盘监控** —  `df -h /` 获取根分区使用率
- **钉钉告警** — 超过阈值自动向钉钉群机器人发送中文告警消息
- **本地日志** — 告警与错误信息记录到 `var/log/monitor.log`，带时间戳和日志级别

 项目结构

```
.
├── check.sh                # 主监控脚本
├── environment             # 钉钉 Webhook 配置（敏感，已 gitignore）
├── example_environment     # Webhook 配置示例模板
├── .gitignore              # Git 忽略规则
└── var/log/monitor.log     # 运行日志（自动生成，已 gitignore）
```

快速开始

 前置条件

- Linux 操作系统（Ubuntu 22.04）
- `curl` 已安装
- 一个钉钉群机器人的 Webhook 地址

1. 克隆仓库

```bash
git clone https://github.com/waffle132/linux-test.git
cd linux-test
```

2. 配置钉钉 Webhook

复制示例配置文件并填入你的钉钉机器人 access_token：

```bash
cp example_environment environment
```

编辑 `environment` 文件，将 `你的token` 替换为真实的 access_token：

```
DINGTALK_WEBHOOK=https://oapi.dingtalk.com/robot/send?access_token=你的真实token
```

> 钉钉机器人创建方式：钉钉群 → 群设置 → 智能群助手 → 添加机器人 → 自定义（通过 Webhook 接入）

3. 运行监控脚本

```bash
chmod +x check.sh
./check.sh
```

4. 设置定时任务（可选）

将脚本加入 crontab 实现定时监控，例如每 5 分钟检查一次：

```bash
*/5 * * * * /path/to/linux-test/check.sh
```

配置说明

告警阈值

编辑 `check.sh` 开头的变量来调整阈值（默认均为 10%）：

```bash
mem_threshold=10    # 内存使用率阈值 (%)
cpu_threshold=10    # CPU 使用率阈值 (%)
disk_threshold=10   # 磁盘使用率阈值 (%)
```

 钉钉消息格式

示例：

> ⚠️ 警告：当前内存使用率为 85.3%，超过10%，建议清理内存或增加内存容量。

`send_dingding()` 函数中的 `message` 内容可按需修改。

日志

日志文件位于 `var/log/monitor.log`，格式为：

```
[2026-07-31 14:30:00] [WARN] 警告：当前内存使用率为 85.3%，超过10%，建议清理内存或增加内存容量。
[2026-07-31 14:31:00] [ERROR] 钉钉消息发送失败，HTTP状态码: 500
```

踩坑记录

1. **内存取行问题**：最初用 `free -m | awk 'NR==2'`，在某些容器环境
   可能取错行，目前用NR==2在Ubuntu上稳定，已知在带buffers/cache行的
   老系统需改用 `awk '/Mem/'`。

2. **CPU使用率算法**：一开始想用 `top -bn1` 解析，但输出格式不统一。
   改用读两次 `/proc/stat` 算增量，更准确。已知局限：当前只算
   user+nice+system，未含iowait，高IO场景偏低。

3. **钉钉webhook引号问题**：curl的webhook地址含?和=，必须用单引号
   包裹，否则shell解析出错。

4. **语法问题**误用中文圆角符号导致编译错误，浪费时间排查

5. 在判断语句if((mem > 80)) 最开始写成if（mem > 80），运算符使用错误

6. bash不支持浮点运算 cpu=17.50 if (( cpu > 80 )); then导致错误 **cpu=$(awk 'BEGIN {printf "%.
0f", ...}')

7. 循环忘记以fi结束 

8. df -h 输出 "56%"，% 符号无法参与算术运算

安全提醒

- `environment` 文件包含真实的钉钉 Webhook token，**切勿提交到版本控制**。该文件已在 `.gitignore` 中排除。
- 如需更换 token，直接编辑 `environment` 文件即可，无需修改脚本。
