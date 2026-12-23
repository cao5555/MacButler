import Foundation

struct PingResult {
    let ok: Bool
    let averageMs: Double?
    let detail: String
}

struct SpeedResult {
    let ok: Bool
    let downloadMbps: Double
    let uploadMbps: Double?
    let latencyMs: Double?
    let detail: String
}

struct NetDiagItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let ok: Bool
}

enum NetworkTool {
    static func ping(host: String, count: Int = 3) async -> PingResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let r = Shell.run("/sbin/ping", ["-c", "\(count)", "-W", "1000", host], timeout: 8)
                guard r.status == 0,
                      let line = r.stdout.split(separator: "\n").first(where: { $0.contains("round-trip") || $0.contains("min/avg") }),
                      let eq = line.range(of: "=", options: .backwards) else {
                    continuation.resume(returning: PingResult(ok: false, averageMs: nil, detail: "不可达或超时"))
                    return
                }
                let numbers = line[eq.upperBound...].split(separator: "/").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                if numbers.count >= 2 {
                    continuation.resume(returning: PingResult(ok: true, averageMs: numbers[1],
                                                             detail: String(format: "平均 %.1f ms", numbers[1])))
                } else {
                    continuation.resume(returning: PingResult(ok: true, averageMs: nil, detail: "可达"))
                }
            }
        }
    }

    static func publicIP() async -> String? {
        guard let url = URL(string: "https://api.ipify.org") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 6
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (text?.isEmpty == false) ? text : nil
    }

    static func speedTest() async -> SpeedResult {
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 20
        sessionConfig.timeoutIntervalForResource = 60
        sessionConfig.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        let session = URLSession(configuration: sessionConfig)

        // 1. 延迟探测
        var latencies: [Double] = []
        if let latURL = URL(string: "https://speed.cloudflare.com/__down?bytes=0") {
            for _ in 0..<4 {
                let start = Date()
                if let (_, response) = try? await session.data(from: latURL),
                   (response as? HTTPURLResponse)?.statusCode == 200 {
                    latencies.append(Date().timeIntervalSince(start) * 1000)
                }
            }
        }
        let avgLatency = latencies.isEmpty ? nil : latencies.reduce(0, +) / Double(latencies.count)

        // 2. 下载测速
        let downloadBytes = 25_000_000
        guard let downURL = URL(string: "https://speed.cloudflare.com/__down?bytes=\(downloadBytes)") else {
            return SpeedResult(ok: false, downloadMbps: 0, uploadMbps: nil, latencyMs: avgLatency, detail: "无法构造测速地址")
        }
        let downStart = Date()
        guard let (data, response) = try? await session.data(from: downURL),
              (response as? HTTPURLResponse)?.statusCode == 200, data.count > 100_000 else {
            return SpeedResult(ok: false, downloadMbps: 0, uploadMbps: nil, latencyMs: avgLatency, detail: "测速服务不可用，请检查网络")
        }
        let downElapsed = max(0.001, Date().timeIntervalSince(downStart))
        let downMbps = Double(data.count) * 8 / downElapsed / 1_000_000

        // 3. 上传测速（3 MB）
        var upMbps: Double?
        if let upURL = URL(string: "https://speed.cloudflare.com/__up") {
            let body = Data(repeating: 0x5A, count: 3_000_000)
            var request = URLRequest(url: upURL)
            request.httpMethod = "POST"
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            let upStart = Date()
            if let (_, resp) = try? await session.upload(for: request, from: body),
               (resp as? HTTPURLResponse)?.statusCode == 200 {
                let elapsed = max(0.001, Date().timeIntervalSince(upStart))
                upMbps = 3_000_000.0 * 8 / elapsed / 1_000_000
            }
        }
        let detail = String(format: "Cloudflare 节点 · 下载 %d MB", data.count / 1_000_000)
        return SpeedResult(ok: true, downloadMbps: downMbps, uploadMbps: upMbps,
                           latencyMs: avgLatency, detail: detail)
    }

    static func diagnose() async -> [NetDiagItem] {
        var items: [NetDiagItem] = []

        // 默认路由
        let route = Shell.run("/sbin/route", ["-n", "get", "default"], timeout: 5)
        func field(_ name: String) -> String? {
            for line in route.stdout.split(separator: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix(name + ":") {
                    return trimmed.dropFirst(name.count + 1).trimmingCharacters(in: .whitespaces)
                }
            }
            return nil
        }
        let iface = field("interface")
        let gateway = field("gateway")
        if let iface = iface {
            let localIP = Shell.run("/usr/sbin/ipconfig", ["getifaddr", iface], timeout: 3).stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            items.append(NetDiagItem(title: "默认路由", detail: "\(iface) · 网关 \(gateway ?? "-") · 本机 \(localIP.isEmpty ? "-" : localIP)", ok: true))
        } else {
            items.append(NetDiagItem(title: "默认路由", detail: "未找到默认路由，可能未连接网络", ok: false))
        }

        // DNS
        let dnsRun = Shell.run("/usr/sbin/scutil", ["--dns"], timeout: 5)
        var dnsServers: [String] = []
        for line in dnsRun.stdout.split(separator: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("nameserver["), let colon = t.lastIndex(of: ":") {
                let ip = t[t.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                if !ip.isEmpty && !dnsServers.contains(ip) { dnsServers.append(ip) }
            }
        }
        items.append(NetDiagItem(title: "DNS 服务器", detail: dnsServers.isEmpty ? "未读取到 DNS 配置" : dnsServers.prefix(3).joined(separator: "、"), ok: !dnsServers.isEmpty))

        // 网关延迟
        if let gateway = gateway {
            let r = await ping(host: gateway, count: 3)
            items.append(NetDiagItem(title: "网关延迟", detail: "\(gateway) · \(r.detail)", ok: r.ok))
        } else {
            items.append(NetDiagItem(title: "网关延迟", detail: "无网关可探测", ok: false))
        }

        // 国内连通性
        let cn = await ping(host: "223.5.5.5", count: 3)
        items.append(NetDiagItem(title: "国内连通性 (223.5.5.5)", detail: cn.detail, ok: cn.ok))

        // 国际连通性
        let intl = await ping(host: "1.1.1.1", count: 3)
        items.append(NetDiagItem(title: "国际连通性 (1.1.1.1)", detail: intl.detail, ok: intl.ok))

        // HTTPS 可达性
        if let url = URL(string: "https://captive.apple.com/hotspot-detect.html") {
            var request = URLRequest(url: url)
            request.timeoutInterval = 6
            request.cachePolicy = .reloadIgnoringLocalCacheData
            if let (_, response) = try? await URLSession.shared.data(for: request),
               let code = (response as? HTTPURLResponse)?.statusCode {
                items.append(NetDiagItem(title: "HTTPS 访问", detail: " captive.apple.com 返回 \(code)", ok: code == 200))
            } else {
                items.append(NetDiagItem(title: "HTTPS 访问", detail: "请求失败，可能被网络拦截", ok: false))
            }
        }

        if let ip = await publicIP() {
            items.append(NetDiagItem(title: "公网出口 IP", detail: ip, ok: true))
        } else {
            items.append(NetDiagItem(title: "公网出口 IP", detail: "无法获取（可能无外网或被拦截）", ok: false))
        }
        return items
    }
}
