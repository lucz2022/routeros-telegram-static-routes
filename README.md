# routeros-telegram-static-routes

把 Telegram 官方网段同步成 MikroTik RouterOS 静态路由。

官方文件 [cidr.txt](https://core.telegram.org/resources/cidr.txt) 只有 CIDR，不能直接导入成路由。本项目会：

1. 下载官方网段，失败时改用本仓库每日镜像
2. 过滤空行、注释和 IPv6
3. 按网关写成 `/ip route`
4. 只管理带指定 `comment` 的路由：新增缺失项，删除已下线项
5. 下载失败或 IPv4 数量过少时，保留现有路由

## 适用场景

旁路由或二级网关场景，例如：

```text
dst-address=<Telegram CIDR> gateway=192.168.2.253 comment=telegram-openclash
```

默认只同步 IPv4。IPv6 需要单独提供 IPv6 网关后，把脚本里的 `syncIpv6` 改为 `true`。

## 文件

| 路径 | 作用 |
| --- | --- |
| `routeros/telegram-routes-sync.rsc` | RouterOS 同步脚本 |
| `routeros/install.rsc` | 在路由器上安装脚本和每日计划任务 |
| `dist/telegram-cidr.txt` | 官方列表镜像 |
| `dist/telegram-ipv4.txt` | 仅 IPv4 |
| `dist/telegram-ipv6.txt` | 仅 IPv6 |
| `scripts/generate_dist.py` | 生成 `dist/` |

## 安装到 RouterOS

1. 编辑 `routeros/telegram-routes-sync.rsc` 顶部配置：
   - `gateway`：下一跳，例如旁路由 IP
   - `routeComment`：托管路由备注
   - `primaryUrl` / `fallbackUrl`
2. 把 `telegram-routes-sync.rsc` 上传到路由器 Files
3. 执行：

```routeros
/system script add name=telegram-routes-sync policy=ftp,read,write,test dont-require-permissions=yes source=[/file get telegram-routes-sync.rsc contents]
/system scheduler add name=telegram-routes-sync interval=1d start-time=04:15:00 on-event=telegram-routes-sync policy=ftp,read,write,test
/system script run telegram-routes-sync
/ip route print where comment="telegram-openclash"
```

也可以上传两个 rsc 后执行 `/import file-name=install.rsc`。

脚本需要 `ftp`、`read`、`write`、`test` 权限，因为要下载文件并改路由。

## 安全行为

- 只改 `comment` 匹配的路由
- 已存在但备注不同的同网段路由会跳过，避免覆盖手工路由
- 官方源和镜像都失败时不改路由
- IPv4 少于 5 条时不改路由

## 本地生成镜像

```bash
python scripts/generate_dist.py --out-dir dist
```

GitHub Actions 每天从官方源更新 `dist/`。

## License

MIT
