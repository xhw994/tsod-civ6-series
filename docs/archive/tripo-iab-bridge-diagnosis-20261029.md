# Tripo 内置浏览器 DCC 断开诊断

日期：2026-10-29（America/Vancouver）。本次诊断未消费 Studio credits，未修改模型、插件持久文件或连接协议。

## 已验证

- 本次开始时 Blender 已退出，60600/9876 未监听。通过现有 DSH `/launch` 恢复唯一 GUI 实例，加载装配副本 v007，DSH doctor 为 ok。
- 内置浏览器 DOM 已恢复，Studio 登录有效，余额 2770。
- 分别使用键盘和普通点击开启 Blender bridge，两次均到达本机 `127.0.0.1:60600` 并完成 Tripo Studio 1.1.0 握手。
- 两次握手后分别约 0.304 秒、0.235 秒断开。服务端收到浏览器的 1000 正常关闭帧，然后回应 1000；`received_first=true`。因此本次是客户端先关闭连接，不是服务端拒绝连接或 120 秒心跳超时。
- 两次连接没有出现旧客户端抢占记录。未观察到与该次断开对应的网页控制台异常；这不排除未被日志接口捕获的浮窗异常。
- 原始证据：`models/star-temple/inspection/bridge-diagnostics/connections.jsonl`。

## 最可能的触发链路（尚待手动浮窗观察确认）

当前 Tripo 公开页面模块 `C1hcjB6D.js` 显示：

1. WebSocket 状态 OPEN 后调用 DCC 浮窗打开函数。
2. 该函数使用 `window.documentPictureInPicture.requestWindow` 创建独立小窗。
3. 小窗 pagehide 后经过 300 ms 检查 closed，随后将 pipWindow 清空。
4. pipWindow 变空且 WebSocket 未关闭时，主动调用 disconnect。

因此最可疑的是内置浏览器对 Document Picture-in-Picture 小窗的生命周期处理，导致 Tripo 网页主动关闭已成功建立的 bridge。服务端关闭码不能单独证明具体哪段网页代码触发，暂不把该推断写成已确认的内置浏览器缺陷。

公开模块来源：
- https://tripo-webapp-assets.tripo3d.ai/studio-prod/_nuxt/C1hcjB6D.js
- https://tripo-webapp-assets.tripo3d.ai/studio-prod/_nuxt/BkDpdxEv.js
- https://tripo-webapp-assets.tripo3d.ai/studio-prod/_nuxt/DySLnM7o.js

公开代码证据摘录保存在同目录 `public-source-evidence.json`。只读取公开脚本，未执行下载脚本，未读取 cookies、token 或浏览器私有存储。

Tripo 官方 Blender bridge 指南明确列出支持 Chrome 116+、Edge 116+、Opera 102+，其余浏览器不支持，并使用 mini window 进行导出：
https://www.tripo3d.ai/blog/tripo-dcc-bridge-for-blender

## 处置

- 已请求用户在内置页面手动开启一次，观察小浮窗是否闪现后消失，排除自动化输入差异。
- 不采用修改握手版本、开放外网监听、关闭浏览器安全保护等无证据修法。
- 保持用户要求的内置浏览器工作流时，可用 Studio 正常下载 GLB/FBX 后通过 DSH 导入；这是文件传输回退，不使用另行计费的 Tripo API。
- 拓扑清理仍是未最终验收的候选 v007；F05 尚未提交生成。不得将本次连接诊断视为这些资产任务已经完成。

## 手动复测补充

用户确认：网页和 Blender 两端都先显示连接成功/Active，随后自动断连；未明确观察到小浮窗的出现或关闭。

18:41:29、18:41:42、18:41:44、18:41:51（America/Vancouver）的四次连接均由同一内置 Chromium 客户端完成握手，随后分别于 301.40、305.58、302.74、301.31 ms 收到客户端发出的 1000 正常关闭帧。手动操作同样复现，排除了仅由自动化键盘/点击方式造成的解释。时序与公开代码的 300 ms 浮窗关闭检查高度吻合，但关闭码与时序仍不是浮窗事件的直接证据。

当前应用日志没有提供与该次连接对应的 Document PiP 开关错误或调用栈，无法用现有接口进一步直接证明具体触发者。结论保持为：客户端主动关闭已确认；Document PiP 生命周期兼容性是高度可疑的原因，尚未最终证实。没有验证过的内置浏览器修复方案。

复测结束后，已通过 DSH 恢复原始握手处理函数，移除临时内存诊断包装。插件持久文件、协议版本、安全配置和模型文件均未更改。

## 主 Edge 网页控制恢复

用户随后授权改用主浏览器网页 DOM，继续禁止整个桌面/全屏 Computer Use。

2026-10-29 18:50:49（America/Vancouver），通过已连接的 Edge 扩展打开同一 Studio 资产页面并启用 Blender bridge。网页持续显示 Connected；随后 DSH 只读查询确认 1 个活动客户端、closed=false，User-Agent 包含 Edg/156.0.0.0。经过后续工具往返再次读取面板，仍为 Connected，没有复现内置浏览器约 300 ms 自动断开。此为连接验证，尚未执行本次新的模型传输。

证据图：`models/star-temple/inspection/bridge-diagnostics/edge-bridge-connected.jpg`。

后续使用主 Edge 网页 DOM 操作 Tripo；Blender 继续走 DSH。未消费 credits，余额仍为 2770。
